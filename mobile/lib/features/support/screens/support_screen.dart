import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/state/list_page.dart';
import '../../../core/state/load_state.dart';
import '../../../core/widgets/active_polling.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../models/support_availability.dart';
import '../models/ticket.dart';
import '../support_copy.dart';
import '../viewmodels/support_availability_viewmodel.dart';
import '../viewmodels/tickets_viewmodel.dart';
import '../widgets/service_client_sheet.dart';
import '../widgets/support_ticket_row.dart';

/// Maquette 53 : « Service client » (contacts directs et demandes au support).
class const SupportScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Service client',
      signedOutMessage: 'Connectez-vous pour contacter le support.',
      builder: (context, _) => const _Board(),
    );
  }
}

class const _Board() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tickets = context.watch<TicketsViewModel>();
    return ActivePolling(
      onActiveChanged: tickets.setActive,
      child: PlancheScaffold(
        title: 'Service client',
        body: PlancheLoadBody<ListPage<TicketSummary>>(
          state: tickets.state,
          onRetry: tickets.load,
          emptyBuilder: (_) => const SizedBox.shrink(),
          builder: (context, page) => RefreshIndicator(
            onRefresh: () async {
              await context.read<SupportAvailabilityViewModel>().load();
              await tickets.load();
            },
            child: _Tickets(viewModel: tickets, page: page),
          ),
        ),
      ),
    );
  }
}

class const _Tickets({
  required final TicketsViewModel viewModel,
  required final ListPage<TicketSummary> page,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        PlancheLayout.edge,
        4,
        PlancheLayout.edge,
        PlancheScaffold.bottomSpace(context, hasDock: false),
      ),
      children: [
        const _Availability(),
        const SizedBox(height: PlancheLayout.gap),
        PlancheList(
          children: [
            PlancheRow(
              title: 'Nous contacter',
              subtitle: 'WhatsApp, appel ou e-mail',
              icon: PlancheIcons.chatBubble2,
              onTap: () => showServiceClientSheet(context),
            ),
            PlancheRow(
              title: 'Nouvelle demande',
              subtitle: 'Écrire au support depuis l’application',
              icon: PlancheIcons.plus,
              onTap: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.newSupportTicket,
              ),
            ),
          ],
        ),
        const SizedBox(height: PlancheLayout.gap),
        const PlancheNote(
          icon: PlancheIcons.lockFill,
          text: supportPrivacyText,
        ),
        if (viewModel.pollNotice case final notice?) ...[
          const SizedBox(height: PlancheLayout.gap),
          PlancheNote(
            icon: PlancheIcons.exclamationmarkCircle,
            tone: PlancheTone.warning,
            text: 'Actualisation automatique en pause. $notice',
          ),
        ],
        const PlancheSectionHeader(title: 'Mes demandes'),
        const SizedBox(height: 8),
        if (page.items.isEmpty)
          const PlancheEmpty(
            icon: PlancheIcons.bubbleLeftFill,
            title: 'Aucune demande',
            message: 'Vous n’avez aucune demande. Ouvrez-en une pour joindre le support.',
          )
        else
          PlancheList(
            children: [
              for (final ticket in page.items)
                SupportTicketRow(
                  ticket: ticket,
                  now: now,
                  onOpen: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.supportTicket,
                    arguments: ResourceArgs(ticket.id),
                  ),
                ),
            ],
          ),
        if (page.hasMore) ...[
          if (viewModel.loadMoreError case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: PlancheNote(
                text: error,
                icon: PlancheIcons.exclamationmarkCircle,
                tone: PlancheTone.danger,
              ),
            ),
          Center(
            child: PlancheTextButton(
              label: viewModel.loadingMore ? 'Chargement…' : 'Afficher plus',
              onPressed: viewModel.loadingMore ? null : viewModel.loadMore,
            ),
          ),
        ],
      ],
    );
  }
}

class const _Availability() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupportAvailabilityViewModel>();
    final known = viewModel.state.dataOrNull;
    if (known != null) return _Status(availability: known);
    return switch (viewModel.state) {
      Failed<SupportAvailability>(:final message) => PlancheErrorState(
        message: 'Horaires du support indisponibles. $message',
        onRetry: viewModel.load,
      ),
      _ => Semantics(
        label: 'Chargement des horaires du support',
        child: const LinearProgressIndicator(),
      ),
    };
  }
}

class const _Status({required final SupportAvailability availability})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheList(
      children: [
        PlancheRow(
          title: availability.online
              ? 'Support en ligne'
              : 'Support hors ligne',
          subtitle:
              '${availability.hoursLabel}. ${availability.responseLabel}.',
          icon: PlancheIcons.clock,
          iconTone: availability.online ? PlancheTone.ok : PlancheTone.neutral,
        ),
      ],
    );
  }
}
