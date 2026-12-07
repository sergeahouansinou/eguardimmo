import '../../../core/models/money.dart';
import '../../../core/security/payment_redirect_policy.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/payment_sheet.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/state/idempotent_writes.dart';
import '../../../core/utils/api_error_text.dart';
import '../../../core/utils/poller.dart';
import '../models/online_payment.dart';
import '../services/tenant_payments_service.dart';

enum PayStep() {
  select,
  confirm,
  result,
}

class PayRentViewModel(
  final TenantPaymentsService _service,
  final String leaseId, {
  required final PaymentRedirectPolicy redirects,
  required final PaymentSheet sheet,
  super.logger,
}) extends AsyncViewModel<PaymentOptions>
    with IdempotentWrites<PaymentOptions> {
  static const pollInterval = Duration(seconds: 5);
  static const emptySelection = 'Sélectionnez au moins une échéance à régler.';
  static const redirectRefused =
      'La page de paiement reçue n’est pas reconnue : elle n’a pas été ouverte. Contactez votre agence.';
  static const sheetUnavailable =
      'La fenêtre de paiement n’a pas pu s’ouvrir. Réessayez dans un instant.';

  Set<String>? _selected;
  OnlineMethod? _method;
  PayStep _step = PayStep.select;
  String? _selectionError;
  OnlinePayment? _payment;
  String? _statusError;
  String? _sheetError;
  String? _submittedId;
  bool _presenting = false;
  Poller? _poller;
  bool _active = false;
  int _revision = 0;

  PayStep get step => _step;
  String? get selectionError => _selectionError;
  OnlinePayment? get payment => _payment;
  String? get statusError => _statusError;
  String? get sheetError => _sheetError;
  bool get presenting => _presenting;

  /// Paiement validé dans la fenêtre, en attente du webhook : ni reprise ni
  /// annulation, l'intention n'est plus modifiable chez le prestataire.
  bool get submitted => _submittedId != null && _submittedId == _payment?.id;

  Uri? get checkoutUrl {
    final url = _payment?.redirectUrl;
    return _payment?.presentation == PaymentPresentation.redirect &&
            url != null &&
            redirects.allows(url)
        ? url
        : null;
  }

  PaymentSheetRequest? get sheetRequest {
    final current = _payment;
    return current != null &&
            current.presentation == PaymentPresentation.sheet &&
            current.status == OnlinePaymentStatus.pending &&
            !submitted
        ? current.sheet
        : null;
  }

  bool get canResume =>
      !submitted && (checkoutUrl != null || sheetRequest != null);

  String? get checkoutError {
    final current = _payment;
    if (current == null || !current.status.isLive) return null;
    if (current.presentation == PaymentPresentation.sheet) {
      return current.status == OnlinePaymentStatus.pending &&
              current.sheet == null
          ? sheetUnavailable
          : null;
    }
    final url = current.redirectUrl;
    return url != null && !redirects.allows(url) ? redirectRefused : null;
  }

  List<OnlinePayment> get inProgress =>
      state.dataOrNull?.inProgress ?? const [];

  List<PayableInstallment> get payable =>
      state.dataOrNull?.installments ?? const [];

  Set<String> get selected =>
      _selected ?? {for (final installment in payable) installment.id};

  OnlineMethod? get method => _method ?? state.dataOrNull?.methods.firstOrNull;

  /// Somme des restes dus sélectionnés ; absente si les devises diffèrent.
  Money? get selectedTotal {
    final amounts = [
      for (final installment in payable)
        if (selected.contains(installment.id)) installment.remaining,
    ];
    if (amounts.isEmpty) return null;
    final currency = amounts.first.currency;
    if (amounts.any((m) => m.currency != currency)) return null;
    return amounts.reduce((a, b) => a + b);
  }

  @override
  Future<PaymentOptions> fetch() => _service.options(leaseId);

  void toggle(String installmentId) {
    final next = {...selected};
    if (!next.remove(installmentId)) next.add(installmentId);
    _selected = next;
    _selectionError = null;
    notifySafely();
  }

  void choose(OnlineMethod method) {
    _method = method;
    notifySafely();
  }

  void review() {
    if (selected.isEmpty || method == null) {
      _selectionError = emptySelection;
    } else {
      _selectionError = null;
      _step = PayStep.confirm;
    }
    notifySafely();
  }

  void edit() {
    _step = PayStep.select;
    notifySafely();
  }

  Future<WriteResult> pay() async {
    if (_payment?.status.isLive ?? false) return const WriteIgnored();
    final ids = [
      for (final installment in payable)
        if (selected.contains(installment.id)) installment.id,
    ];
    final chosen = method!;
    return write('$leaseId|${ids.join(',')}|${chosen.wire}', (key) async {
      _payment = await _service.create(
        leaseId: leaseId,
        installmentIds: ids,
        method: chosen,
        clientId: key,
      );
      _step = PayStep.result;
      _statusError = null;
      _sheetError = null;
      _revision++;
      _warnIfRefused();
      _syncPolling();
    });
  }

  void resume(OnlinePayment payment) {
    _payment = payment;
    _step = PayStep.result;
    _statusError = null;
    _sheetError = null;
    _revision++;
    _warnIfRefused();
    _syncPolling();
    notifySafely();
  }

  Future<void> restart() async {
    _payment = null;
    _selected = null;
    _step = PayStep.select;
    _statusError = null;
    _sheetError = null;
    _revision++;
    _syncPolling();
    notifySafely();
    await load();
  }

  Future<void> openSheet() async {
    final request = sheetRequest;
    if (request == null || _presenting) return;
    final paymentId = _payment!.id;
    _presenting = true;
    _sheetError = null;
    notifySafely();
    final outcome = await sheet.present(request);
    _presenting = false;
    switch (outcome) {
      case PaymentSheetCompleted():
        _submittedId = paymentId;
        notifySafely();
        await refreshStatus();
      case PaymentSheetCanceled():
        notifySafely();
      case PaymentSheetFailed():
        _sheetError = sheetUnavailable;
        notifySafely();
    }
  }

  Future<void> refreshStatus() async {
    try {
      await _fetchStatus();
    } on Exception catch (error, stack) {
      _reportStatusFailure(error, stack);
    }
  }

  Future<WriteResult> cancel() {
    final current = _payment!;
    return write('cancel|${current.id}', (_) async {
      _payment = await _service.cancel(current.id);
      _revision++;
      _syncPolling();
    });
  }

  Future<void> _fetchStatus() async {
    final current = _payment;
    if (current == null) return;
    final revision = _revision;
    final fresh = await _service.payment(current.id);
    if (revision != _revision) return;
    _payment = fresh;
    _revision++;
    _statusError = null;
    _syncPolling();
    notifySafely();
  }

  void _reportStatusFailure(Object error, [StackTrace? stack]) {
    if (error is ApiException) {
      _statusError = ApiErrorText.of(error);
    } else {
      logger.error('Statut du paiement illisible', error: error, stack: stack);
      _statusError = AsyncViewModel.genericFailure;
    }
    notifySafely();
  }

  void _warnIfRefused() {
    if (checkoutError == redirectRefused) {
      logger.warning(
        'Page de paiement hors liste blanche : ${_payment?.redirectUrl?.host}',
      );
    }
  }

  void setActive(bool active) {
    _active = active;
    _syncPolling();
  }

  void _syncPolling() {
    final live = _payment?.status.isLive ?? false;
    if (_active && live) {
      (_poller ??= Poller(
        pollInterval,
        _fetchStatus,
        onFailure: (error, {required isFinal}) => _reportStatusFailure(error),
      )).start();
    } else {
      _poller?.stop();
    }
  }

  @override
  void dispose() {
    _poller?.stop();
    super.dispose();
  }
}
