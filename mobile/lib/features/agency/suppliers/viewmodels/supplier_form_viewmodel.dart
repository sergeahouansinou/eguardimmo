import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/supplier_party.dart';
import '../models/supplier_profile.dart';
import '../models/trade_term.dart';
import '../services/suppliers_service.dart';

typedef _Snapshot = ({Set<String> trades, bool preferred, String payment});

/// Création ou modification d'un prestataire. À la création, le contact vient
/// de l'annuaire ; à la modification, il est figé. « Dernier fournisseur »
/// reprend métiers, préférence et délai du fournisseur le plus récent.
class SupplierFormViewModel(
  final SuppliersService _service,
  final String organization, {
  final SupplierProfile? editing,
  super.logger,
}) extends AsyncViewModel<List<TradeTerm>>
    with IdempotentWrites<List<TradeTerm>> {
  static const contactRequired = 'Sélectionnez un contact de l’annuaire.';
  static const termsInvalid = 'Saisissez un nombre entier entre 0 et 365.';
  static const repeatMessage = 'Repris du dernier fournisseur.';
  static const nothingToRepeat = 'Aucun fournisseur à reprendre.';

  PartyHit? _contact;
  late final Set<String> _trades = {...?editing?.tradeTermIds};
  late bool _preferred = editing?.preferred ?? false;
  late String _payment = editing?.paymentTermsDays?.toString() ?? '';
  late String _note = editing?.internalNote ?? '';
  bool _tried = false;
  String? _expressMessage;
  _Snapshot? _undo;
  SupplierProfile? _saved;

  PartyHit? get contact => _contact;
  Set<String> get trades => _trades;
  bool get preferred => _preferred;
  String get payment => _payment;
  String get note => _note;
  String? get expressMessage => _expressMessage;
  SupplierProfile? get saved => _saved;
  bool get isEditing => editing != null;

  @override
  Future<List<TradeTerm>> fetch() => _service.tradeTerms(organization);

  int? get _days {
    final text = _payment.trim();
    if (text.isEmpty) return null;
    final value = int.tryParse(text);
    return value != null && value >= 0 && value <= 365 ? value : -1;
  }

  String? get paymentError => _days == -1 ? termsInvalid : null;

  String? get contactError =>
      _tried && editing == null && _contact == null ? contactRequired : null;

  int get missingCount => editing == null && _contact == null ? 1 : 0;

  void pickContact(PartyHit value) {
    _contact = value;
    notifySafely();
  }

  void toggleTrade(String id) {
    if (!_trades.remove(id)) _trades.add(id);
    notifySafely();
  }

  void togglePreferred() {
    _preferred = !_preferred;
    notifySafely();
  }

  void setPayment(String value) {
    _payment = value;
    notifySafely();
  }

  void setNote(String value) => _note = value;

  Future<String?> repeatLast() async {
    final all = await _service.list(organization);
    if (all.isEmpty) return nothingToRepeat;
    final last = all.reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
    _undo = (trades: {..._trades}, preferred: _preferred, payment: _payment);
    _trades
      ..clear()
      ..addAll(last.tradeTermIds);
    _preferred = last.preferred;
    _payment = last.paymentTermsDays?.toString() ?? '';
    _expressMessage = repeatMessage;
    notifySafely();
    return null;
  }

  void undoExpress() {
    final snapshot = _undo;
    if (snapshot == null) return;
    _trades
      ..clear()
      ..addAll(snapshot.trades);
    _preferred = snapshot.preferred;
    _payment = snapshot.payment;
    _expressMessage = null;
    _undo = null;
    notifySafely();
  }

  SupplierInput _input() => SupplierInput(
    tradeTermIds: _trades.toList(),
    preferred: _preferred,
    paymentTermsDays: _days,
    internalNote: _note.trim().isEmpty ? null : _note.trim(),
    customFields: editing?.customFields,
  );

  Future<WriteResult?> submit() async {
    _tried = true;
    notifySafely();
    final target = editing;
    final contact = _contact;
    if (paymentError != null || (target == null && contact == null)) {
      return null;
    }
    final input = _input();
    return write('${target?.id ?? contact?.id}|${input.toBody()}', (_) async {
      _saved = target == null
          ? await _service.create(organization, contact!.id, input)
          : await _service.update(organization, target.id, input);
    });
  }
}
