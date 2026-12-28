import 'dart:async';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../forms/number_input.dart';
import '../../leads/models/agency_lead.dart';
import '../../leads/services/agency_leads_service.dart';
import '../../shared/lookup_models.dart';
import '../../shared/lookup_service.dart';
import '../models/lease_availability.dart';
import '../models/lease_create_form.dart';
import '../models/lease_detail.dart';
import '../models/lease_enums.dart';
import '../models/lease_regime.dart';
import '../services/lease_errors.dart';
import '../services/leases_service.dart';
import '../services/regime_lookup.dart';
import 'lease_form_viewmodel.dart';
import 'lease_writes.dart';

class LeaseCreateViewModel(
  final LeasesService _service,
  final AgencyLeadsService _leads,
  final LookupService _lookup,
  final AppClock _clock,
  final String organization, {
  final UnitOption? initialUnit,
  final PartyOption? initialTenant,
  super.logger,
}) extends AsyncViewModel<LeaseFormContext> with LeaseWrites<LeaseFormContext> {
  static const stepCount = 4;
  static const stepNames = [
    'Bien et logement',
    'Locataire',
    'Conditions',
    'Récapitulatif',
  ];
  static const noPreviousLease = 'Aucun bail précédent sur ce logement.';
  static const nothingFromLead =
      'Rien à reprendre de ce lead : aucun contact correspondant ni prix mensuel.';
  static const regimesLoadingText =
      'Chargement des types de bail du logement en cours.';
  static const templateMessage = 'Modèle de l’agence appliqué.';

  final LeaseCreateForm form = LeaseCreateForm();
  int _step = 0;
  List<Regime> _regimes = const [];
  bool _regimesLoading = false;
  String? _regimesError;
  bool _unsupported = false;
  int _regimeTicket = 0;
  UnitAvailability _availability = UnitAvailability.idle;
  int _availabilityTicket = 0;
  String? _error;
  String? _quickMessage;
  LeaseCreateForm? _undo;
  bool _quickBusy = false;
  CreatedLease? _created;
  LeaseFormContext? _context;

  int get step => _step;
  List<Regime> get regimes => _regimes;
  bool get regimesLoading => _regimesLoading;
  String? get regimesError => _regimesError;
  bool get jurisdictionUnsupported => _unsupported;
  UnitAvailability get availability => _availability;
  String? get error => _error;
  String? get quickMessage => _quickMessage;
  bool get quickBusy => _quickBusy;
  CreatedLease? get created => _created;
  bool get isLast => _step == stepCount - 1;

  @override
  Future<LeaseFormContext> fetch() async {
    final context = await LeaseFormContext.load(_service, organization);
    if (context.component((term) => term.isRent) == null) {
      throw const FormatException('Composante « Loyer » absente du catalogue');
    }
    _context = context;
    final now = _clock.now();
    form.startsOn ??= DateTime(now.year, now.month + 1);
    form.tenant ??= initialTenant;
    final unit = initialUnit;
    if (unit != null && form.unit == null) {
      form.unit = unit;
      await _loadRegimes();
    }
    return context;
  }

  void edit(void Function(LeaseCreateForm form) change) {
    change(form);
    _error = null;
    notifySafely();
  }

  Future<void> chooseUnit(UnitOption unit) async {
    final changed = form.unit?.id != unit.id;
    form
      ..unit = unit
      ..regime = changed ? null : form.regime;
    _error = null;
    if (!changed) {
      notifySafely();
      return;
    }
    _availability = UnitAvailability.idle;
    await _loadRegimes();
  }

  void chooseRegime(Regime regime) {
    form
      ..regime = regime
      ..duration = '${regime.defaults.durationMonths}'
      ..tacit = regime.defaults.tacitRenewal;
    _error = null;
    notifySafely();
  }

  Future<void> reloadRegimes() => _loadRegimes();

  Future<void> _loadRegimes({String? preferred}) async {
    final unit = form.unit;
    final ticket = ++_regimeTicket;
    _regimes = const [];
    _regimesError = null;
    _unsupported = false;
    if (unit == null) {
      notifySafely();
      return;
    }
    _regimesLoading = true;
    notifySafely();
    final lookup = await lookupRegimes(_service, organization, unit.id, logger);
    if (ticket != _regimeTicket) return;
    switch (lookup) {
      case RegimesFound(:final regimes):
        _regimes = regimes;
        final keep = preferred ?? form.regime?.key;
        final match = regimes.where((r) => r.key == keep).firstOrNull;
        if (match != null) {
          form.regime = match;
        } else if (regimes.isNotEmpty) {
          form
            ..regime = regimes.first
            ..duration = '${regimes.first.defaults.durationMonths}'
            ..tacit = regimes.first.defaults.tacitRenewal;
        }
      case RegimesUnsupported():
        _unsupported = true;
      case RegimesFailed(:final message):
        _regimesError = message;
    }
    _regimesLoading = false;
    notifySafely();
  }

  String? _problem(int step) {
    if (step == 0) {
      if (form.unit != null) {
        if (_regimesLoading) return regimesLoadingText;
        if (_unsupported) return LeaseErrors.jurisdictionUnsupported;
        if (_regimesError case final message?) return message;
      }
      return form.validateUnit();
    }
    final base = form.validateStep(step);
    if (base != null || step != 2) return base;
    final context = _context;
    if (form.chargesMinor > 0 &&
        context?.component((t) => t.isCharges) == null) {
      return 'La composante « Charges » est absente du catalogue de l’agence.';
    }
    if (form.depositMinor > 0 &&
        context?.component((t) => t.isDeposit) == null) {
      return 'La composante « Dépôt de garantie » est absente du catalogue de l’agence.';
    }
    return null;
  }

  void next() {
    final problem = _problem(_step);
    if (problem != null) {
      _error = problem;
      notifySafely();
      return;
    }
    if (_step < stepCount - 1) {
      _step++;
      _error = null;
      if (isLast) unawaited(checkAvailability());
    }
    notifySafely();
  }

  void back() {
    if (_step == 0) return;
    _step--;
    _error = null;
    notifySafely();
  }

  Future<void> checkAvailability() async {
    final unit = form.unit;
    final start = form.startsOn;
    final months = form.durationMonths;
    if (unit == null || start == null || months == null || months < 1) {
      _availability = UnitAvailability.idle;
      notifySafely();
      return;
    }
    final ticket = ++_availabilityTicket;
    _availability = UnitAvailability.checking;
    notifySafely();
    UnitAvailability result;
    try {
      result = UnitAvailability.of(
        await _service.unitLeases(organization, unit.id),
        startsOn: start,
        durationMonths: months,
      );
    } on ApiException {
      result = UnitAvailability.unknown;
    } on Exception catch (error, stack) {
      logger.error('Occupation illisible', error: error, stack: stack);
      result = UnitAvailability.unknown;
    }
    if (ticket != _availabilityTicket) return;
    _availability = result;
    notifySafely();
  }

  Future<WriteResult> submit() async {
    for (var step = 0; step < stepCount - 1; step++) {
      final problem = _problem(step);
      if (problem != null) {
        _step = step;
        _error = problem;
        notifySafely();
        return WriteRefused(problem);
      }
    }
    if (form.checks(_availability).any((c) => c.state == CheckState.ko)) {
      _error = LeaseCreateForm.checksFailed;
      notifySafely();
      return const WriteRefused(LeaseCreateForm.checksFailed);
    }
    final context = _context!;
    _error = null;
    final draft = form.toDraft(
      rentTerm: context.component((t) => t.isRent)!,
      chargesTerm: context.component((t) => t.isCharges),
      depositTerm: context.component((t) => t.isDeposit),
    );
    final result = await guarded(() async {
      _created = await _service.create(organization, draft.createBody());
    }, creates: true);
    if (result is WriteRefused) {
      _error =
          result.fieldErrors.values
              .expand((messages) => messages)
              .firstOrNull ??
          result.message;
      if (result.fieldErrors.isNotEmpty) {
        _step = result.fieldErrors.keys.map(_stepOf).reduce(_min);
      }
      notifySafely();
    }
    return result;
  }

  static int _min(int a, int b) => a < b ? a : b;

  static int _stepOf(String key) {
    if (key.startsWith('units') || key == 'regime_key') return 0;
    return key.startsWith('parties') ? 1 : 2;
  }

  void undoQuick() {
    final before = _undo;
    if (before == null) return;
    form.restore(before);
    _undo = null;
    _quickMessage = null;
    _error = null;
    notifySafely();
  }

  void applyTemplate() {
    _remember();
    final regime = form.regime ?? _regimes.firstOrNull;
    form
      ..regime = regime
      ..duration = regime == null ? '' : '${regime.defaults.durationMonths}'
      ..tacit = regime?.defaults.tacitRenewal ?? true
      ..dueDay = LeaseCreateForm.defaultDueDay
      ..billing = BillingTiming.advance
      ..periodicity = Periodicity.monthly
      ..payment = PaymentMethod.directDebit
      ..rent = ''
      ..charges = ''
      ..deposit = ''
      ..note = ''
      ..guarantor = null
      ..guaranteeLimit = '';
    _quickMessage = templateMessage;
    _error = null;
    notifySafely();
  }

  Future<void> applyLastLease() => _quick(() async {
    final unit = form.unit;
    if (unit == null) throw const _QuickRefused(LeaseCreateForm.unitMissing);
    final all = await _service.unitLeases(organization, unit.id);
    final candidates = [
      for (final lease in all)
        if (lease.status == LeaseStatus.signed ||
            lease.status == LeaseStatus.terminated)
          lease,
    ]..sort((a, b) => b.startsOn.compareTo(a.startsOn));
    if (candidates.isEmpty) throw const _QuickRefused(noPreviousLease);
    final lease = await _service.lease(organization, candidates.first.id);
    _remember();
    _copy(lease);
    return 'Conditions du bail précédent reprises.';
  });

  void _copy(Lease lease) {
    final key = lease.summary.regimeKey;
    final regime = _regimes.where((r) => r.key == key).firstOrNull;
    final tenants = _tenantsOf(lease);
    String? amount(bool Function(LeaseTerm term) matches) {
      final terms =
          [
            for (final term in lease.terms)
              if (matches(term)) term,
          ]..sort(
            (a, b) => a.inForce == b.inForce
                ? b.validFrom.compareTo(a.validFrom)
                : (a.inForce ? -1 : 1),
          );
      if (terms.isEmpty) return null;
      final money = terms.first.amount;
      return NumberInput.minorToText(
        money.minor,
        decimals: Formatters.decimalsFor(money.currency),
      );
    }

    form
      ..regime = regime ?? form.regime
      ..duration = '${lease.summary.durationMonths}'
      ..tacit = lease.summary.tacitRenewal
      ..periodicity = lease.summary.periodicity
      ..billing = lease.billingTiming
      ..payment = lease.paymentMethod ?? form.payment
      ..dueDay = '${lease.dueDay}'
      ..rent = amount((t) => t.component.isRent) ?? ''
      ..charges = amount((t) => t.component.isCharges) ?? ''
      ..deposit = amount((t) => t.component.isDeposit) ?? '';
    if (tenants.isNotEmpty) {
      form
        ..tenant = tenants.first
        ..coTenants = tenants.skip(1).toList();
    }
  }

  List<PartyOption> _tenantsOf(Lease lease) {
    final lines = lease.openTenants.isNotEmpty
        ? lease.openTenants
        : [
            for (final line in lease.parties)
              if (line.role == PartyRole.tenant) line,
          ];
    final seen = <String>{};
    return [
      for (final line in lines)
        if (!line.party.anonymized && seen.add(line.party.id))
          PartyOption(
            id: line.party.id,
            name: line.party.name,
            kind: line.party.kind,
          ),
    ];
  }

  Future<List<AgencyLead>> loadLeads() => _leads.list(organization);

  Future<void> applyLead(AgencyLead lead) => _quick(() async {
    final candidates = await _lookup.parties(
      organization,
      q: lead.requesterName,
    );
    final email = lead.email?.trim().toLowerCase();
    final name = lead.requesterName.trim().toLowerCase();
    final byEmail = [
      for (final party in candidates)
        if (email != null && party.email?.toLowerCase() == email) party,
    ];
    final byName = [
      for (final party in candidates)
        if (party.name.trim().toLowerCase() == name) party,
    ];
    final matches = byEmail.length == 1 ? byEmail : byName;
    final tenant = matches.length == 1 ? matches.single : null;
    final price = lead.listing.price;
    final monthly = price != null && lead.listing.priceUnit != 'night';
    final sameCurrency = price != null && price.currency == form.currency;
    final rent = monthly && sameCurrency
        ? NumberInput.minorToText(
            price.minor,
            decimals: Formatters.decimalsFor(price.currency),
          )
        : null;
    if (tenant == null && rent == null) {
      throw const _QuickRefused(nothingFromLead);
    }
    _remember();
    if (tenant != null) {
      form
        ..tenant = tenant
        ..coTenants = [
          for (final other in form.coTenants)
            if (other.id != tenant.id) other,
        ];
    }
    if (rent != null) form.rent = rent;
    if (tenant != null && rent != null) {
      return 'Locataire et loyer repris du lead.';
    }
    return tenant != null
        ? 'Locataire repris du lead.'
        : 'Loyer repris du lead : aucun contact correspondant.';
  });

  void _remember() => _undo ??= form.copy();

  Future<void> _quick(Future<String> Function() action) async {
    if (_quickBusy) return;
    _quickBusy = true;
    _error = null;
    notifySafely();
    try {
      _quickMessage = await action();
    } on _QuickRefused catch (refusal) {
      _error = refusal.message;
    } on ApiException catch (failure) {
      _error = LeaseErrors.text(failure);
    } on Exception catch (failure, stack) {
      logger.error(
        'Remplissage rapide impossible',
        error: failure,
        stack: stack,
      );
      _error = AsyncViewModel.genericFailure;
    } finally {
      _quickBusy = false;
      notifySafely();
    }
  }
}

class const _QuickRefused(final String message) implements Exception {}
