import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../shared/lookup_models.dart';
import '../../suppliers/viewmodels/parallel_reads.dart';
import '../models/lease_draft.dart';
import '../models/lease_regime.dart';
import '../services/lease_errors.dart';
import '../services/leases_service.dart';
import 'lease_writes.dart';

class const LeaseFormContext({
  required final List<TermOption> components,
  required final List<CustomField> customFields,
  required final Map<String, List<TermOption>> vocabularies,
}) {}

class LeaseFormViewModel(
  final LeasesService _service,
  final String organization, {
  final String? leaseId,
  final UnitOption? initialUnit,
  super.logger,
}) extends AsyncViewModel<LeaseFormContext> with LeaseWrites<LeaseFormContext> {
  static const stepTitles = [
    'Lot & locataires',
    'Loyer & composantes',
    'Conditions & envoi',
  ];

  final LeaseDraft draft = LeaseDraft();
  int _step = 0;
  List<Regime> _regimes = const [];
  bool _regimesLoading = false;
  String? _regimesError;
  bool _unsupported = false;
  DraftErrors _errors = const {};
  String? _submitError;
  String? _createdId;
  int _regimeTicket = 0;

  int get step => _step;
  bool get isLastStep => draft.signed || _step == stepTitles.length - 1;
  List<Regime> get regimes => _regimes;
  bool get regimesLoading => _regimesLoading;
  String? get regimesError => _regimesError;
  bool get jurisdictionUnsupported => _unsupported;
  DraftErrors get errors => _errors;
  String? get submitError => _submitError;
  String? get createdId => _createdId;
  bool get isEdit => leaseId != null;

  String? errorOf(String key) {
    final messages = _errors[key];
    return messages == null || messages.isEmpty ? null : messages.first;
  }

  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<LeaseFormContext> fetch() async {
    final (components, fields) = await readBoth(
      _service.vocabularyTerms(organization, 'lease_component'),
      _service.customFields(organization),
    );
    final vocabularies = <String, List<TermOption>>{};
    for (final field in fields) {
      final vocabulary = field.vocabulary;
      if (field.type == CustomFieldType.term && vocabulary != null) {
        vocabularies[vocabulary] = await _service.vocabularyTerms(
          organization,
          vocabulary,
        );
      }
    }
    if (leaseId != null && draft.leaseId == null) {
      final lease = await _service.lease(organization, leaseId!);
      final loaded = LeaseDraft.fromLease(lease);
      draft
        ..leaseId = loaded.leaseId
        ..lockVersion = loaded.lockVersion
        ..signed = loaded.signed
        ..startsOn = loaded.startsOn
        ..durationText = loaded.durationText
        ..tacitRenewal = loaded.tacitRenewal
        ..dueDayText = loaded.dueDayText
        ..periodicity = loaded.periodicity
        ..billingTiming = loaded.billingTiming
        ..paymentMethod = loaded.paymentMethod
        ..jurisdictionData = loaded.jurisdictionData
        ..customFields = loaded.customFields
        ..note = loaded.note
        ..units = loaded.units
        ..parties = loaded.parties
        ..terms = loaded.terms;
      if (!draft.signed) await _loadRegimes(preferred: lease.summary.regimeKey);
    } else if (initialUnit != null && draft.units.isEmpty) {
      draft.units = [DraftUnit(unit: initialUnit!, isMain: true)];
      await _loadRegimes();
    }
    return LeaseFormContext(
      components: components,
      customFields: fields,
      vocabularies: vocabularies,
    );
  }

  void update(void Function(LeaseDraft draft) change, {String? clears}) {
    change(draft);
    if (clears != null) {
      _errors = {
        for (final entry in _errors.entries)
          if (!entry.key.startsWith(clears)) entry.key: entry.value,
      };
    }
    _submitError = null;
    notifySafely();
  }

  Future<void> setMainUnit(UnitOption unit) async {
    final others = [
      for (final line in draft.units)
        if (!line.isMain && line.unit.id != unit.id) line,
    ];
    final previous = draft.mainUnit?.unit.id;
    draft.units = [DraftUnit(unit: unit, isMain: true), ...others];
    _errors = {
      for (final entry in _errors.entries)
        if (!entry.key.startsWith('units')) entry.key: entry.value,
    };
    if (previous != unit.id) {
      draft.chooseRegime(null);
      await _loadRegimes();
    } else {
      notifySafely();
    }
  }

  Future<void> reloadRegimes() => _loadRegimes();

  Future<void> _loadRegimes({String? preferred}) async {
    final main = draft.mainUnit;
    final ticket = ++_regimeTicket;
    _regimes = const [];
    _regimesError = null;
    _unsupported = false;
    if (main == null) {
      notifySafely();
      return;
    }
    _regimesLoading = true;
    notifySafely();
    try {
      final found = await _service.regimes(organization, main.unit.id);
      if (ticket != _regimeTicket) return;
      _regimes = found;
      final keep = preferred ?? draft.regime?.key;
      final match = found.where((r) => r.key == keep).firstOrNull;
      if (match != null) {
        final wasEdit = draft.isEdit;
        draft.regime = match;
        if (!wasEdit) draft.chooseRegime(match);
      } else if (found.length == 1) {
        draft.chooseRegime(found.single);
      }
    } on ApiException catch (error) {
      if (ticket != _regimeTicket) return;
      if (error.code == 'jurisdiction_unsupported') {
        _unsupported = true;
      } else {
        _regimesError = LeaseErrors.text(error);
      }
    } on Exception catch (error, stack) {
      logger.error('Régimes illisibles', error: error, stack: stack);
      if (ticket == _regimeTicket) {
        _regimesError = AsyncViewModel.genericFailure;
      }
    } finally {
      if (ticket == _regimeTicket) {
        _regimesLoading = false;
        notifySafely();
      }
    }
  }

  void chooseRegime(Regime regime) {
    draft.chooseRegime(regime);
    _errors = {
      for (final entry in _errors.entries)
        if (entry.key != 'regime_key') entry.key: entry.value,
    };
    notifySafely();
  }

  static int stepOf(String key) {
    if (key.startsWith('units') ||
        key.startsWith('parties') ||
        key == 'regime_key') {
      return 0;
    }
    return key.startsWith('terms') ? 1 : 2;
  }

  bool get canContinue => !_unsupported && !_regimesLoading;

  bool next() {
    final found = draft.validate();
    final here = {
      for (final entry in found.entries)
        if (stepOf(entry.key) == _step) entry.key: entry.value,
    };
    _errors = found;
    if (here.isNotEmpty) {
      notifySafely();
      return false;
    }
    if (_step < stepTitles.length - 1) _step++;
    notifySafely();
    return true;
  }

  void back() {
    if (_step == 0) return;
    _step--;
    notifySafely();
  }

  void goTo(int step) {
    if (step < 0 || step > _step) return;
    _step = step;
    notifySafely();
  }

  Future<WriteResult> submit() async {
    if (draft.signed) return _send();
    final found = draft.validate();
    if (found.isNotEmpty) {
      _errors = found;
      _step = found.keys.map(stepOf).reduce((a, b) => a < b ? a : b);
      notifySafely();
      return const WriteRefused('Corrigez les champs signalés.');
    }
    return _send();
  }

  Future<WriteResult> _send() async {
    _submitError = null;
    final edit = draft.isEdit;
    final result = await guarded(() async {
      if (!edit) {
        _createdId = await _service.create(organization, draft.createBody());
      } else if (draft.signed) {
        await _service.update(organization, draft.leaseId!, draft.lightBody());
      } else {
        await _service.update(organization, draft.leaseId!, draft.updateBody());
      }
    }, creates: !edit);
    if (result is WriteRefused) {
      _submitError = result.message;
      if (result.fieldErrors.isNotEmpty) {
        _errors = result.fieldErrors;
        _step = result.fieldErrors.keys
            .map(stepOf)
            .reduce((a, b) => a < b ? a : b);
      }
      if (result.status == 409 && edit) await _reloadVersion();
      notifySafely();
    }
    return result;
  }

  Future<void> _reloadVersion() async {
    try {
      final lease = await _service.lease(organization, draft.leaseId!);
      draft.lockVersion = lease.lockVersion;
    } on Exception catch (error, stack) {
      logger.error('Version du bail illisible', error: error, stack: stack);
    }
  }
}
