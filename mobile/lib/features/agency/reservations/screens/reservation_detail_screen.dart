import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../models/reservation.dart';
import '../models/reservation_status.dart';
import '../viewmodels/reservation_viewmodel.dart';
import '../widgets/reservation_cancel_sheet.dart';
import '../widgets/reservation_detail_cards.dart';
import '../widgets/reservation_icons.dart';

class const ReservationDetailScreen({super.key}) extends StatelessWidget {
  Future<void> _report(
    BuildContext context,
    WriteResult result,
    String success,
  ) async {
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showKitToast(context, success);
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _markPaid(BuildContext context) async {
    final result = await context.read<ReservationViewModel>().markPaid();
    if (context.mounted) {
      await _report(
        context,
        result,
        'Paiement enregistré, réservation confirmée',
      );
    }
  }

  Future<void> _cancel(BuildContext context, Reservation reservation) async {
    final viewModel = context.read<ReservationViewModel>();
    final reason = await showReservationCancelSheet(context, reservation);
    if (reason == null || !context.mounted) return;
    final result = await viewModel.cancel(reason);
    if (context.mounted) await _report(context, result, 'Réservation annulée');
  }

  Widget? _dock(BuildContext context, ReservationViewModel viewModel) {
    final r = viewModel.state.dataOrNull;
    if (r == null) return null;
    final canMarkPaid = r.isPending && r.source == ReservationSource.agency;
    final cancel = r.canCancel
        ? KitDockAction(
            label: 'Annuler la réservation',
            onPressed: viewModel.busy ? null : () => _cancel(context, r),
          )
        : null;
    if (!canMarkPaid && cancel == null) return null;
    return KitDock(
      primaryLabel: canMarkPaid ? 'Marquer comme payé' : null,
      primaryBusy: viewModel.busy,
      onPrimary: canMarkPaid ? () => _markPaid(context) : null,
      left: cancel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReservationViewModel>();
    return KitScreen(
      title: 'Réservation',
      actions: [
        KitIconButton(
          icon: ReservationIcons.calendar,
          tooltip: 'Voir dans le calendrier',
          size: 18,
          onPressed: () => Navigator.pushNamed<Object?>(
            context,
            RouteName.agencyReservationCalendar,
          ),
        ),
      ],
      dock: _dock(context, viewModel),
      body: AsyncBody<Reservation>(
        state: viewModel.state,
        skeleton: SkeletonKind.detail,
        onRetry: viewModel.load,
        builder: (context, r) => KitList(
          onRefresh: viewModel.load,
          children: [
            ReservationHeaderCard(reservation: r),
            if (r.isPending) ReservationPendingCard(reservation: r),
            if (r.isCancelled) ReservationCancelledCard(reservation: r),
            const KitSection(title: 'Séjour'),
            ReservationStayFacts(reservation: r),
            const KitSection(title: 'Voyageur'),
            ReservationTravelerCard(reservation: r),
            const KitSection(title: 'Prix'),
            ReservationPriceFacts(reservation: r),
            if (r.cancellation case final info?) ...[
              KitSection(title: ReservationRules.title(info), rule: false),
              ReservationRules(reservation: r),
            ],
            const KitSection(title: 'Historique'),
            ReservationHistory(reservation: r),
          ],
        ),
      ),
    );
  }
}
