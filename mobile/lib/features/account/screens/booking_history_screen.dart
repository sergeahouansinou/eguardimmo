import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../sebook/models/booking.dart';
import '../../sebook/models/booking_filter.dart';
import '../../sebook/viewmodels/bookings_viewmodel.dart';
import '../widgets/account_scroll.dart';
import '../widgets/history/booking_cancel_dialog.dart';
import '../widgets/history/booking_detail_sheet.dart';
import '../widgets/history/booking_row.dart';
import '../widgets/history/history_toolbar.dart';
import '../widgets/planche_session_gate.dart';

/// Maquette 50 : « Historique des réservations ».
class const BookingHistoryScreen({super.key}) extends StatelessWidget {
  static const title = 'Historique des réservations';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour voir vos réservations.',
      builder: (context, _) => const _BookingHistoryView(),
    );
  }
}

class const _BookingHistoryView() extends StatefulWidget {
  @override
  State<_BookingHistoryView> createState() => _BookingHistoryViewState();
}

class _BookingHistoryViewState() extends State<_BookingHistoryView> {
  final TextEditingController _search = TextEditingController();
  BookingFilter _filter = BookingFilter.all;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _cancel(BookingsViewModel viewModel, Booking booking) async {
    if (!await confirmBookingCancel(context, booking) || !mounted) return;
    final outcome = await viewModel.cancel(booking);
    if (!mounted) return;
    final error = outcome.error;
    showPlancheToast(
      context,
      error ?? 'Réservation annulée',
      warning: error != null,
    );
  }

  void _open(BookingsViewModel viewModel, Booking booking) {
    final cancellable = booking.canCancel(viewModel.today);
    showBookingDetail(
      context,
      booking: booking,
      canCancel: cancellable,
      onPay: () {
        if (mounted) {
          Navigator.pushNamed<Object?>(context, RouteName.accountBookingsToPay);
        }
      },
      onCancel: () => _cancel(viewModel, booking),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<BookingsViewModel>();
    final items = viewModel.history(_filter, _query);
    return PlancheScaffold(
      title: BookingHistoryScreen.title,
      body: PlancheLoadBody<List<Booking>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        emptyBuilder: (_) =>
            const _Empty(message: 'Vos réservations apparaîtront ici.'),
        isEmpty: (all) => all.isEmpty,
        builder: (context, all) => AccountScroll(
          onRefresh: viewModel.load,
          children: [
            HistoryToolbar<BookingFilter>(
              controller: _search,
              placeholder: 'Rechercher un logement, une ville…',
              searchLabel: 'Rechercher une réservation',
              onQuery: (value) => setState(() => _query = value),
              selected: _filter,
              onSelected: (value) => setState(() => _filter = value),
              options: [
                for (final filter in BookingFilter.values)
                  PlancheStatusOption(value: filter, label: filter.label),
              ],
            ),
            if (items.isEmpty)
              const _Empty(message: 'Modifiez votre recherche ou vos filtres.')
            else
              PlancheList(
                children: [
                  for (final booking in items)
                    BookingRow(
                      booking: booking,
                      onTap: () => _open(viewModel, booking),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class const _Empty({required final String message}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheEmpty(
      icon: PlancheIcons.calendar,
      title: 'Aucune réservation',
      message: message,
    );
  }
}
