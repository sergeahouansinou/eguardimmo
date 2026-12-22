import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/amount_input.dart';
import '../../housekeeping/services/housekeeping_lookup_service.dart';
import '../../maintenance/services/maintenance_catalog_service.dart';
import '../../planning/models/date_input.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../../shared/lookup_models.dart';
import '../../suppliers/models/supplier_profile.dart';
import '../../suppliers/services/document_file_picker.dart';
import '../../suppliers/services/suppliers_service.dart';
import '../models/contract_input.dart';
import '../models/supplier_contract.dart';
import '../services/contracts_service.dart';

class const ContractFormData({
  required final List<SupplierProfile> suppliers,
  required final List<PropertyOption> properties,
  required final String currency,
  required final List<SupplierContract> renewable,
}) {}

typedef _Snapshot = ({
  SupplierProfile? supplier,
  String title,
  String? propertyId,
  String amount,
  ContractFrequency frequency,
  String start,
  String end,
  bool autoRenew,
  String notice,
  String contact,
});

/// Création ou modification d'un contrat. À la création le contrat naît en
/// brouillon ; le document est joint après coup : un échec de la pièce jointe
/// laisse le brouillon créé et le dit.
class ContractFormViewModel(
  final ContractsService _contracts,
  final SuppliersService _suppliers,
  final HousekeepingLookupService _lookup,
  final MaintenanceCatalogService _catalog,
  final String organization, {
  final SupplierContract? editing,
  final SupplierProfile? presetSupplier,
  super.logger,
}) extends AsyncViewModel<ContractFormData>
    with IdempotentWrites<ContractFormData> {
  static const supplierRequired = 'Veuillez sélectionner un fournisseur.';
  static const titleRequired = 'Le titre est obligatoire.';
  static const amountInvalid =
      'Saisissez un montant supérieur à 0, avec 2 décimales au plus.';
  static const startInvalid =
      'Veuillez saisir une date de début valide (JJ/MM/AAAA).';
  static const endInvalid =
      'La date de fin doit être valide et postérieure au début.';
  static const noticeInvalid = 'Saisissez un nombre entier de jours.';
  static const repeatMessage = 'Repris du contrat précédent.';
  static const attachmentFailed =
      'Le contrat est créé en brouillon, mais le document n’a pas pu être joint : ';

  late SupplierProfile? _supplier = presetSupplier;
  String _title = editing?.title ?? '';
  String _description = editing?.description ?? '';
  String? _propertyId = editing?.property?.id;
  late String _amount = '';
  ContractFrequency _frequency =
      editing?.frequency ?? ContractFrequency.monthly;
  late String _start = editing == null
      ? ''
      : DateInput.format(editing!.startsOn);
  late String _end = editing?.endsOn == null
      ? ''
      : DateInput.format(editing!.endsOn!);
  bool _autoRenew = editing?.autoRenew ?? false;
  late String _notice = editing?.renewalNoticeDays?.toString() ?? '';
  String _contact = editing?.contactName ?? '';
  PickedDocument? _document;
  SupplierContract? _renews;
  bool _tried = false;
  String? _expressMessage;
  _Snapshot? _undo;
  SupplierContract? _saved;
  String? _attachmentError;

  SupplierProfile? get supplier => _supplier;
  String get title => _title;
  String get description => _description;
  String? get propertyId => _propertyId;
  String get amount => _amount;
  ContractFrequency get frequency => _frequency;
  String get start => _start;
  String get end => _end;
  bool get autoRenew => _autoRenew;
  String get notice => _notice;
  String get contact => _contact;
  PickedDocument? get document => _document;
  String? get expressMessage => _expressMessage;
  SupplierContract? get saved => _saved;
  String? get attachmentError => _attachmentError;
  bool get isEditing => editing != null;

  @override
  Future<ContractFormData> fetch() async {
    final (suppliers, properties, currency, contracts) = await (
      _suppliers.list(organization),
      _lookup.properties(organization),
      _catalog.currency(organization),
      editing == null
          ? _contracts.list(organization)
          : Future.value(const <SupplierContract>[]),
    ).read;
    final data = ContractFormData(
      suppliers: [
        for (final supplier in suppliers)
          if (supplier.status != SupplierStatus.archived &&
              !supplier.anonymized)
            supplier,
      ],
      properties: properties,
      currency: currency,
      renewable: [
        for (final contract in contracts)
          if (contract.canRenew) contract,
      ],
    );
    if (editing != null && _amount.isEmpty) {
      _amount = AmountInput.editable(editing!.amount.minor, currency);
    }
    _supplier ??= editing == null
        ? null
        : suppliers.where((s) => s.id == editing!.supplier.id).firstOrNull;
    return data;
  }

  String get _currency => state.dataOrNull?.currency ?? 'EUR';

  int? get _amountMinor {
    final minor = AmountInput.parseMinor(_amount, _currency);
    return minor != null && minor > 0 ? minor : null;
  }

  DateTime? get _startDay => DateInput.parse(_start);

  DateTime? get _endDay => _end.trim().isEmpty ? null : DateInput.parse(_end);

  bool get _endOk {
    if (_end.trim().isEmpty) return true;
    final end = _endDay;
    final begin = _startDay;
    return end != null && (begin == null || !end.isBefore(begin));
  }

  int? get _noticeDays {
    final text = _notice.trim();
    if (text.isEmpty) return null;
    final value = int.tryParse(text);
    return value != null && value >= 0 && value <= 365 ? value : -1;
  }

  bool get _supplierOk => isEditing || _supplier != null;
  bool get _titleOk => _title.trim().isNotEmpty;

  String? get supplierError => _tried && !_supplierOk ? supplierRequired : null;
  String? get titleError => _tried && !_titleOk ? titleRequired : null;
  String? get amountError =>
      (_tried || _amount.isNotEmpty) && _amountMinor == null
      ? amountInvalid
      : null;
  String? get startError =>
      (_tried || _start.isNotEmpty) && _startDay == null ? startInvalid : null;
  String? get endError => _endOk ? null : endInvalid;
  String? get noticeError =>
      _autoRenew && _noticeDays == -1 ? noticeInvalid : null;

  int get missingCount =>
      (_supplierOk ? 0 : 1) +
      (_titleOk ? 0 : 1) +
      (_amountMinor == null ? 1 : 0) +
      (_startDay == null ? 1 : 0);

  void pickSupplier(SupplierProfile value) {
    _supplier = value;
    if (_renews != null && _renews!.supplier.id != value.id) _renews = null;
    notifySafely();
  }

  void setTitle(String value) => _edit(() => _title = value);

  void setDescription(String value) => _description = value;

  void setProperty(String? id) {
    _propertyId = id;
    notifySafely();
  }

  void setAmount(String value) => _edit(() => _amount = value);

  void setFrequency(ContractFrequency value) {
    _frequency = value;
    notifySafely();
  }

  void setStart(String value) => _edit(() => _start = value);

  void setEnd(String value) => _edit(() => _end = value);

  void toggleAutoRenew() {
    _autoRenew = !_autoRenew;
    notifySafely();
  }

  void setNotice(String value) => _edit(() => _notice = value);

  void setContact(String value) => _contact = value;

  void setDocument(PickedDocument? value) {
    _document = value;
    notifySafely();
  }

  void _edit(void Function() assign) {
    assign();
    notifySafely();
  }

  /// « Renouveler » : reprend un contrat actif ou expiré du fournisseur ; la
  /// nouvelle période commence le lendemain de l'ancienne.
  void renew(SupplierContract previous) {
    final data = state.dataOrNull;
    _undo = (
      supplier: _supplier,
      title: _title,
      propertyId: _propertyId,
      amount: _amount,
      frequency: _frequency,
      start: _start,
      end: _end,
      autoRenew: _autoRenew,
      notice: _notice,
      contact: _contact,
    );
    _renews = previous;
    _supplier = data?.suppliers
        .where((supplier) => supplier.id == previous.supplier.id)
        .firstOrNull;
    _title = previous.title;
    _propertyId = previous.property?.id;
    _amount = AmountInput.editable(previous.amount.minor, _currency);
    _frequency = previous.frequency;
    final end = previous.endsOn;
    _start = end == null
        ? ''
        : DateInput.format(DateTime(end.year, end.month, end.day + 1));
    _end = '';
    _autoRenew = previous.autoRenew;
    _notice = previous.renewalNoticeDays?.toString() ?? '';
    _contact = previous.contactName ?? '';
    _expressMessage = 'Repris du contrat ${previous.reference}.';
    notifySafely();
  }

  void undoExpress() {
    final snapshot = _undo;
    if (snapshot == null) return;
    _supplier = snapshot.supplier;
    _title = snapshot.title;
    _propertyId = snapshot.propertyId;
    _amount = snapshot.amount;
    _frequency = snapshot.frequency;
    _start = snapshot.start;
    _end = snapshot.end;
    _autoRenew = snapshot.autoRenew;
    _notice = snapshot.notice;
    _contact = snapshot.contact;
    _renews = null;
    _expressMessage = null;
    _undo = null;
    notifySafely();
  }

  ContractInput _input(int amount, DateTime start) => ContractInput(
    title: _title,
    description: _description,
    propertyId: _propertyId,
    amountMinor: amount,
    frequency: _frequency,
    startsOn: start,
    endsOn: _endDay,
    autoRenew: _autoRenew,
    renewalNoticeDays: _noticeDays == -1 ? null : _noticeDays,
    contactName: _contact,
  );

  Future<WriteResult?> submit() async {
    _tried = true;
    notifySafely();
    final amount = _amountMinor;
    final start = _startDay;
    final supplier = _supplier;
    if (!_supplierOk ||
        !_titleOk ||
        amount == null ||
        start == null ||
        !_endOk ||
        noticeError != null) {
      return null;
    }
    final input = _input(amount, start);
    final target = editing;
    final document = _document;
    return write(
      '${target?.id ?? supplier?.id}|${_renews?.id}|${input.fingerprint}|${document?.name}',
      (_) async {
        var contract = target == null
            ? await _contracts.create(
                organization,
                supplier!.id,
                input,
                renewsContractId: _renews?.id,
              )
            : await _contracts.update(organization, target, input);
        _saved = contract;
        if (document != null) {
          try {
            contract = await _contracts.attachDocument(
              organization,
              contract.id,
              document.bytes,
              fileName: document.name,
              mimeType: document.mimeType,
            );
            _saved = contract;
          } on ApiException catch (error) {
            _attachmentError = '$attachmentFailed${error.message}';
          }
        }
      },
    );
  }
}
