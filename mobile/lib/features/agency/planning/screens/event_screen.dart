import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/nav_tile.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/event_detail.dart';
import '../services/planning_lookup_service.dart';
import '../viewmodels/event_viewmodel.dart';
import '../widgets/planning_links.dart';
import '../widgets/planning_support.dart';

class const EventScreen({super.key}) extends StatefulWidget {
  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState()
    extends State<EventScreen>
    with WriteReporting<EventScreen> {
  Future<void> _edit(EventDetail detail) async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPlanningEventForm,
      arguments: ItemArgs(detail.event),
    );
    if (saved == true && mounted) {
      await context.read<EventViewModel>().load();
    }
  }

  Future<void> _cancel(EventViewModel viewModel, EventDetail detail) async {
    final series = detail.event.isRecurring
        ? ' L’annulation s’applique à toute la série.'
        : '';
    final confirmed = await confirmAction(
      context,
      title: 'Annuler cet événement ?',
      message:
          '« ${detail.event.title} » ne figurera plus dans l’agenda.$series',
      confirmLabel: 'Annuler l’événement',
      keepLabel: 'Conserver',
    );
    if (confirmed) await report(viewModel.cancel, 'Événement annulé.');
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<EventViewModel>();
    final canManage = canManagePlanning(context);
    final detail = viewModel.state.dataOrNull;
    final editable = canManage && detail != null && !detail.event.isCancelled;
    return SubPageScaffold(
      title: 'Événement',
      fallbackRoute: RouteName.agencyPlanningHome,
      action: editable
          ? AppIconButton(
              icon: Icons.edit_outlined,
              tooltip: 'Modifier l’événement',
              onPressed: () => _edit(detail),
            )
          : null,
      footer: editable
          ? AppButton(
              label: 'Annuler l’événement',
              style: AppButtonStyle.dangerOutline,
              expanded: true,
              loading: viewModel.busy,
              onPressed: () => _cancel(viewModel, detail),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<EventDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, data) => _Content(data: data, error: writeError),
        ),
      ),
    );
  }
}

class const _Content({required final EventDetail data, final String? error})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final event = data.event;
    final viewModel = context.read<EventViewModel>();
    final links = PlanningLinks(
      lookup: context.read<PlanningLookupService>(),
      organization: viewModel.organization,
    );
    final when = event.allDay ? 'Toute la journée' : 'À ${event.startTime}';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (event.isCancelled) ...[
          const InlineMessage(
            tone: PillTone.warning,
            message: 'Cet événement est annulé.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (error != null) ...[
          InlineMessage(message: error!),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(event.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        StatusPill(label: event.kind.label, tone: PillTone.info),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel(title: 'Quand'),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Début',
              value: Formatters.dateLong(event.startsOn),
            ),
            KeyValueRow(label: 'Horaire', value: when),
            KeyValueRow(label: 'Récurrence', value: event.recurrence.label),
            if (event.recurrenceUntil case final until?)
              KeyValueRow(label: 'Jusqu’au', value: Formatters.dateLong(until)),
            KeyValueRow(
              label: 'Rappel',
              value: reminderLabel(event.reminderOffsetMinutes),
            ),
          ],
        ),
        if (event.isRecurring) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Cet événement se répète : toute modification ou annulation '
            's’applique à toute la série.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        if (data.hasLinkedPlace || event.leaseId != null) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Rattachement'),
          RuledGroup(
            children: [
              if (event.propertyId case final id?)
                NavTile(
                  icon: Icons.apartment_rounded,
                  title: 'Bien',
                  subtitle: data.propertyName ?? 'Nom indisponible',
                  onTap: () => links.openProperty(context, id),
                ),
              if (event.unitId != null)
                _Fact(
                  label: 'Lot',
                  value: data.unitReference ?? 'Nom indisponible',
                ),
              if (event.leaseId case final id?)
                NavTile(
                  icon: Icons.description_outlined,
                  title: 'Bail',
                  subtitle: 'Voir le bail lié',
                  onTap: () => links.openLease(context, id),
                ),
            ],
          ),
        ],
        if (data.attendees.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Participants'),
          RuledFacts(
            children: [
              for (final attendee in data.attendees)
                KeyValueRow(
                  label: attendee.attendee.userId == null
                      ? 'Contact'
                      : 'Membre',
                  value: attendee.label,
                ),
            ],
          ),
        ],
        if (event.notes case final notes?) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Notes'),
          Text(notes, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ],
    );
  }
}

class const _Fact({required final String label, required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    child: KeyValueRow(label: label, value: value),
  );
}
