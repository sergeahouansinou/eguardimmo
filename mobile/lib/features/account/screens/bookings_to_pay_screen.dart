import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../sebook/models/booking.dart';
import '../../sebook/viewmodels/bookings_viewmodel.dart';
import '../utils/history_dates.dart';
import '../utils/money_totals.dart';
import '../widgets/account_scroll.dart';
import '../widgets/history/booking_cancel_dialog.dart';
import '../widgets/history/pay_card.dart';
import '../widgets/history/pay_sheet.dart';
import '../widgets/planche_session_gate.dart';

/// Maquette 52 : « Réservations à payer ».
class const BookingsToPayScreen({super.key}) extends StatelessWidget {
  static const title = 'Réservations à payer';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour voir vos réservations à payer.',
      builder: (context, _) => const _BookingsToPayView(),
    );
  }
}

class const _BookingsToPayView() extends StatelessWidget {
  Future<void> _cancel(
    BuildContext context,
    BookingsViewModel viewModel,
    Booking booking,
  ) async {
    if (!await confirmBookingCancel(context, booking) || !context.mounted) {
      return;
    }
    final outcome = await viewModel.cancel(booking);
    if (!context.mounted) return;
    final error = outcome.error;
    showPlancheToast(
      context,
      error ?? 'Réservation annulée',
      warning: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<BookingsViewModel>();
    final payable = viewModel.payable;
    return PlancheScaffold(
      title: BookingsToPayScreen.title,
      body: PlancheLoadBody<List<Booking>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (_) => payable.isEmpty,
        emptyBuilder: (_) => const _Empty(),
        builder: (context, _) => AccountScroll(
          onRefresh: viewModel.load,
          children: [
            PlancheFrame(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      'Reste à régler',
                      style: PlancheText.t2.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      MoneyTotals.text([
                        for (final booking in payable) booking.total,
                      ], fallbackCurrency: payable.first.total.currency),
                      style: PlancheText.t1.copyWith(
                        fontSize: 20,
                        height: 28 / 20,
                        color: PlancheTone.warning.color,
                      ),
                    ),
                    Text(
                      '${HistoryDates.reservations(payable.length)} · '
                      'paiement à finaliser avant l’échéance',
                      style: PlancheText.t3,
                    ),
                  ],
                ),
              ),
            ),
            PlancheList(
              children: [
                for (final booking in payable)
                  PayCard(
                    booking: booking,
                    cancelling: viewModel.isCancelling(booking.id),
                    onPay: () => showPaySheet(context, booking),
                    onCancel: () => _cancel(context, viewModel, booking),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _Empty() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PlancheEmpty(
          icon: PlancheIcons.checkmarkCircle,
          title: 'Rien à payer',
          message: 'Toutes vos réservations sont réglées.',
        ),
        PlancheTextButton(
          label: 'Voir l’historique',
          onPressed: () => Navigator.pushNamed<Object?>(
            context,
            RouteName.accountBookingHistory,
          ),
        ),
      ],
    );
  }
}
