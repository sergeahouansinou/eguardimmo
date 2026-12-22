import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../../tenant/models/installment.dart';
import '../../tenant/models/online_payment.dart';
import '../../tenant/models/tenant_lease.dart';
import '../../tenant/services/tenant_leases_service.dart';
import '../../tenant/services/tenant_payments_service.dart';
import '../../tenant/services/tenant_rent_service.dart';
import '../models/payment_history.dart';
import '../utils/history_dates.dart';

class const PaymentCancelOutcome({final String? error}) {
  bool get succeeded => error == null;
}

/// Maquette 49 : paiements en ligne de la personne connectée. Les titres
/// (« Loyer de novembre 2026 ») et les lieux viennent des échéances et des
/// baux ; si ces lectures échouent, l'écran affiche l'erreur et « Réessayer »
/// plutôt que des titres inventés.
class PaymentHistoryViewModel(
  final TenantPaymentsService _payments,
  final TenantRentService _rent,
  final TenantLeasesService _leases, {
  super.logger,
}) extends AsyncViewModel<PaymentHistory> {
  final Set<String> _cancelling = {};

  bool isCancelling(String id) => _cancelling.contains(id);

  @override
  Future<PaymentHistory> fetch() async {
    final payments = await _payments.history();
    if (payments.isEmpty) return const PaymentHistory(entries: []);
    final installments = {
      for (final installment in await _rent.installments())
        installment.id: installment,
    };
    final leases = {
      for (final lease in await _leases.leases()) lease.id: lease,
    };
    return PaymentHistory(
      entries: [
        for (final payment in payments)
          PaymentEntry(
            payment: payment,
            title: _title(payment, installments),
            place: _place(leases[payment.leaseId]),
          ),
      ],
    );
  }

  static String _title(
    OnlinePayment payment,
    Map<String, Installment> installments,
  ) {
    final periods = [
      for (final id in payment.installmentIds)
        if (installments[id] case final installment?) installment.periodStart,
    ]..sort();
    if (periods.isEmpty) return 'Paiement de loyer';
    if (periods.length == 1) {
      return 'Loyer ${HistoryDates.ofMonth(periods.first)}';
    }
    return 'Loyers ${HistoryDates.ofMonth(periods.first)} à '
        '${HistoryDates.monthYear(periods.last)}';
  }

  static String _place(TenantLease? lease) {
    if (lease == null) return 'Bail';
    final unit = lease.mainUnit;
    if (unit == null) return lease.reference;
    return '${unit.typeLabel} ${unit.address.city}';
  }

  Future<PaymentCancelOutcome> cancel(OnlinePayment payment) async {
    if (!_cancelling.add(payment.id)) return const PaymentCancelOutcome();
    notifySafely();
    try {
      final updated = await _payments.cancel(payment.id);
      final current = state.dataOrNull;
      if (current != null) {
        replaceData(
          PaymentHistory(
            entries: [
              for (final entry in current.entries)
                entry.payment.id == updated.id
                    ? PaymentEntry(
                        payment: updated,
                        title: entry.title,
                        place: entry.place,
                      )
                    : entry,
            ],
          ),
        );
      }
      return const PaymentCancelOutcome();
    } on ApiException catch (error) {
      return PaymentCancelOutcome(error: error.message);
    } on Exception catch (error, stack) {
      logger.error(
        'Annulation du paiement impossible',
        error: error,
        stack: stack,
      );
      return const PaymentCancelOutcome(error: AsyncViewModel.genericFailure);
    } finally {
      _cancelling.remove(payment.id);
      notifySafely();
    }
  }
}
