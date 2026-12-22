import '../../../../../core/services/api_exception.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/opening_form.dart';
import '../models/opening_lease.dart';
import '../services/opening_balance_service.dart';

class OpeningBalanceViewModel(
  final OpeningBalanceService _service,
  final String _organization,
  final String _leaseId,
  final AppClock _clock,
) extends AsyncViewModel<OpeningLease> with IdempotentWrites<OpeningLease> {
  static const unavailableMessage =
      'Le solde d’ouverture ne peut pas être enregistré : cette fonction n’est pas disponible sur le serveur.';

  OpeningForm? _form;
  bool _tried = false;
  bool _expanded = false;
  bool _exists = false;
  bool _saved = false;
  String? _message;
  String? _installmentId;

  bool get tried => _tried;
  bool get expanded => _expanded;
  bool get exists => _exists;
  bool get saved => _saved;
  String? get message => _message;
  String? get installmentId => _installmentId;
  bool get locked => _saved || _exists;

  OpeningForm form(OpeningLease lease) => _form ??= OpeningForm(
    currency: lease.currency,
    today: _clock.now(),
    date: _dateText(_clock.now()),
  );

  Map<OpeningField, String> get errors =>
      _tried ? (_form?.errors ?? const {}) : const {};

  @override
  Future<OpeningLease> fetch() => _service.lease(_organization, _leaseId);

  void edit({
    String? total,
    String? paid,
    String? date,
    String? source,
    String? note,
  }) {
    final current = _form;
    if (current == null) return;
    _form = current.copyWith(
      total: total,
      paid: paid,
      date: date,
      source: source,
      note: note,
    );
    notifySafely();
  }

  void expand() {
    _expanded = true;
    notifySafely();
  }

  Future<WriteResult> save() async {
    final current = _form;
    if (current == null || locked) return const WriteIgnored();
    _tried = true;
    _message = null;
    if (current.errors.isNotEmpty) {
      notifySafely();
      return const WriteIgnored();
    }
    final fingerprint =
        '${current.total}|${current.paid}|${current.date}|${current.source}|${current.note}';
    final result = await write(fingerprint, (key) async {
      try {
        final receipt = await _service.save(
          _organization,
          _leaseId,
          clientId: key,
          totalMinor: current.totalMinor!,
          paidMinor: current.paidMinor!,
          migratedOn: current.migratedOn!,
          source: current.source,
          note: current.note,
        );
        _installmentId = receipt.installmentId;
        _saved = true;
      } on ApiException catch (error) {
        if (error.code != OpeningBalanceService.existsCode) rethrow;
        _exists = true;
      }
    });
    if (result case WriteRefused(:final message, :final status)) {
      _message = status == 404 || status == 405 ? unavailableMessage : message;
    }
    notifySafely();
    return result;
  }

  static String _dateText(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
