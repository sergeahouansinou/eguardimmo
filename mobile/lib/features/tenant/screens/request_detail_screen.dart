import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/chat/chat_composer.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/timeline.dart';
import '../../../core/widgets/underline_tabs.dart';
import '../models/tenant_intervention.dart';
import '../viewmodels/requests_viewmodel.dart';
import '../widgets/request_card.dart';
import '../widgets/request_photos.dart';

class const RequestDetailScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  static const tabs = ['Détail', 'Photos', 'Échanges'];
  static const photosTab = 1;

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState() extends State<RequestDetailScreen> {
  final _comment = TextEditingController();
  late int _tab = widget.initialTab.clamp(
    0,
    RequestDetailScreen.tabs.length - 1,
  );
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send(RequestDetailViewModel viewModel) async {
    if (_comment.text.trim().isEmpty) {
      setState(() => _error = 'Écrivez un message avant d’envoyer.');
      return;
    }
    final error = await viewModel.comment(_comment.text);
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) _comment.clear();
  }

  Future<void> _cancel(RequestDetailViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler cette demande ?',
      message: 'La demande sera classée comme annulée. Vous pourrez en signaler une nouvelle.',
      confirmLabel: 'Annuler la demande',
      keepLabel: 'Conserver',
    );
    if (!confirmed) return;
    final error = await viewModel.cancel();
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RequestDetailViewModel>();
    final request = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Demande',
      fallbackRoute: RouteName.tenantRequests,
      action: request != null && request.cancellable
          ? TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.palette.onDangerSoft,
              ),
              onPressed: viewModel.busy ? null : () => _cancel(viewModel),
              child: const Text('Annuler la demande'),
            )
          : null,
      bottom: request == null
          ? null
          : UnderlineTabs(
              labels: RequestDetailScreen.tabs,
              selectedIndex: _tab,
              onChanged: (index) => setState(() => _tab = index),
            ),
      body: Column(
        children: [
          Expanded(child: _body(viewModel)),
          if (request != null && _tab == 2 && request.state.isOpen)
            ChatComposer(
              controller: _comment,
              sending: viewModel.busy,
              placeholder: 'Ex. : je suis disponible jeudi matin',
              maxLength: 500,
              onSend: () => _send(viewModel),
            ),
        ],
      ),
    );
  }

  Widget _body(RequestDetailViewModel viewModel) => RefreshIndicator(
    onRefresh: viewModel.load,
    child: AsyncBody<TenantIntervention>(
      state: viewModel.state,
      onRetry: viewModel.load,
      builder: (context, request) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          if (_error case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          switch (_tab) {
            0 => _Detail(request: request),
            1 => RequestPhotos(request: request),
            _ => _History(request: request),
          },
        ],
      ),
    ),
  );
}

class const _Detail({required final TenantIntervention request})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(request.title, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          '${request.reference} · signalée le ${Formatters.dateLong(request.reportedOn)}',
          style: muted,
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: Alignment.centerLeft,
          child: StatusPill(
            label: request.state.label,
            tone: requestTone(request.state),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(request.description, style: theme.textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.section),
        SectionCard(
          title: 'Informations',
          children: [
            if (request.natureLabel case final nature?)
              KeyValueRow(label: 'Nature', value: nature),
            KeyValueRow(label: 'Lieu', value: request.place),
            if (request.urgency case final urgency?)
              KeyValueRow(label: 'Urgence', value: urgency.label),
            if (request.completedOn case final done?)
              KeyValueRow(
                label: 'Terminée le',
                value: Formatters.dateLong(done),
              ),
            if (request.declineReason case final reason?)
              KeyValueRow(label: 'Motif', value: reason),
          ],
        ),
        if (request.visits.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Visites'),
          Timeline(
            entries: [
              for (final visit in request.visits)
                TimelineEntry(
                  title:
                      '${Formatters.dateLong(visit.scheduledOn)}, ${slotLabel(visit.slot)}',
                  meta: [
                    visit.status.label,
                    if (visit.presenceRequired) 'présence demandée',
                  ].join(' · '),
                  icon: Icons.event_outlined,
                  tone: visitTone(visit.status),
                  upcoming:
                      visit.status == VisitStatus.proposed ||
                      visit.status == VisitStatus.confirmed,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Pour confirmer ou déplacer une visite, utilisez votre espace web.',
            style: muted,
          ),
        ],
      ],
    );
  }
}

PillTone visitTone(VisitStatus status) => switch (status) {
  VisitStatus.proposed || VisitStatus.rescheduleRequested => PillTone.warning,
  VisitStatus.confirmed => PillTone.info,
  VisitStatus.done => PillTone.success,
  VisitStatus.cancelled || VisitStatus.noShow => PillTone.neutral,
};

class const _History({required final TenantIntervention request})
    extends StatelessWidget {
  TimelineEntry? _milestone(String kind, {String? meta, String? body}) =>
      switch (kind) {
        'reported' => TimelineEntry(
          title: 'Demande signalée',
          meta: [request.reference, ?meta].join(' · '),
          icon: Icons.flag_outlined,
          tone: PillTone.info,
        ),
        'completed' => TimelineEntry(
          title: 'Intervention terminée',
          meta: meta,
          icon: Icons.check_rounded,
          tone: PillTone.success,
        ),
        'declined' => TimelineEntry(
          title: 'Demande refusée',
          meta: meta,
          body: request.declineReason ?? body,
          icon: Icons.block_rounded,
          tone: PillTone.danger,
        ),
        'cancelled' => TimelineEntry(
          title: 'Demande annulée',
          meta: meta,
          icon: Icons.close_rounded,
        ),
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final events = request.events ?? const <RequestEvent>[];
    final kinds = {for (final event in events) event.kind};
    final closingKind = switch (request.state) {
      RequestState.done => 'completed',
      RequestState.declined => 'declined',
      RequestState.cancelled => 'cancelled',
      _ => null,
    };
    final closing = switch (closingKind) {
      final kind? when !kinds.contains(kind) => _milestone(
        kind,
        meta: switch (request.completedOn) {
          final day? => Formatters.dateLong(day),
          null => null,
        },
      ),
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Historique'),
        const SizedBox(height: AppSpacing.xs),
        Timeline(
          entries: [
            if (!kinds.contains('reported'))
              _milestone(
                'reported',
                meta: Formatters.dateLong(request.reportedOn),
              )!,
            for (final event in events)
              _milestone(
                    event.kind,
                    meta: [
                      if (event.byTenant) 'Par vous' else 'Par l’équipe',
                      Formatters.dateTime(event.createdAt.toLocal()),
                    ].join(' · '),
                    body: event.text,
                  ) ??
                  TimelineEntry(
                    title: event.byTenant ? 'Vous' : 'Équipe de gestion',
                    meta: Formatters.dateTime(event.createdAt.toLocal()),
                    body: event.text,
                    icon: event.byTenant
                        ? Icons.person_outline_rounded
                        : Icons.support_agent_rounded,
                    tone: event.byTenant ? PillTone.neutral : PillTone.info,
                  ),
            ?closing,
          ],
        ),
        if (events.isEmpty && request.state.isOpen) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Aucun échange pour le moment. Écrivez à l’équipe ci-dessous.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.palette.textMuted),
          ),
        ],
      ],
    );
  }
}
