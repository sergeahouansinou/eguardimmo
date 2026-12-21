import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../forms/select_field.dart';
import '../../shared/lookup_service.dart';
import '../../shared/remote_picker.dart';
import '../display/visits_display_specs.dart';
import '../models/visit_format.dart';
import '../models/visit_occurrence.dart';
import '../viewmodels/visits_agenda_viewmodel.dart';
import 'paged_display_list.dart';
import 'visit_tiles.dart';

class const VisitAgendaTab({
  super.key,
  required final VisitsAgendaViewModel viewModel,
}) extends StatefulWidget {
  @override
  State<VisitAgendaTab> createState() => _VisitAgendaTabState();
}

class _VisitAgendaTabState() extends State<VisitAgendaTab> {
  late final ListDisplayController<VisitOccurrence> _display =
      ListDisplayController(
        widget.viewModel.direction == AgendaDirection.upcoming
            ? upcomingVisitsDisplay
            : pastVisitsDisplay,
      );

  @override
  void initState() {
    super.initState();
    unawaited(_display.load());
  }

  @override
  void dispose() {
    _display.dispose();
    super.dispose();
  }

  Future<void> _open(VisitOccurrence visit) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyVisit,
      arguments: ResourceArgs(visit.eventId),
    );
    if (mounted) await widget.viewModel.load();
  }

  List<DisplayGroup<VisitOccurrence>> _group(
    List<VisitOccurrence> shown,
    ListDisplayOptions options,
  ) {
    if (options.sortId != 'date') return [DisplayGroup(items: shown)];
    final groups = <DisplayGroup<VisitOccurrence>>[];
    for (final visit in shown) {
      final last = groups.lastOrNull;
      if (last != null && last.items.first.day == visit.day) {
        last.items.add(visit);
      } else {
        groups.add(
          DisplayGroup(
            title: VisitFormat.dayHeading(
              visit.day,
              today: widget.viewModel.today,
            ),
            items: [visit],
          ),
        );
      }
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final upcoming = viewModel.direction == AgendaDirection.upcoming;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => PagedDisplayList<VisitOccurrence>(
        controller: _display,
        state: viewModel.state.map((agenda) => agenda.items),
        onRefresh: viewModel.load,
        emptyMessage: upcoming
            ? 'Aucune visite planifiée sur cette période.'
            : 'Aucune visite sur cette période.',
        noMatchMessage: 'Aucune visite ne correspond à ces critères.',
        grouper: _group,
        top: _PropertyFilter(viewModel: viewModel),
        footer: viewModel.state.dataOrNull == null
            ? null
            : _MoreFooter(viewModel: viewModel),
        itemBuilder: (context, visit, mode) => VisitTile(
          visit: visit,
          mode: mode,
          showDay: _display.options.sortId != 'date',
          onTap: () => unawaited(_open(visit)),
        ),
      ),
    );
  }
}

class const _PropertyFilter({required final VisitsAgendaViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lookup = context.read<LookupService>();
    Future<void> pick() async {
      final picked = await showRemotePicker<String>(
        context,
        title: 'Bien',
        selected: viewModel.propertyId,
        search: (query) async => [
          for (final property in await lookup.properties(
            viewModel.organization,
            q: query,
          ))
            SelectOption(
              value: property.id,
              label: property.name,
              hint: property.city,
            ),
        ],
      );
      if (picked != null) {
        await viewModel.setProperty(picked.value, picked.label);
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.sm,
        AppSpacing.screenGutter,
        0,
      ),
      child: ActionRow(
        alignment: WrapAlignment.start,
        children: [
          AppButton(
            label: viewModel.propertyName == null
                ? 'Tous les biens'
                : 'Bien : ${viewModel.propertyName}',
            style: AppButtonStyle.ghost,
            onPressed: () => unawaited(pick()),
          ),
          if (viewModel.propertyId != null)
            AppButton(
              label: 'Tous les biens',
              style: AppButtonStyle.ghost,
              onPressed: () => unawaited(viewModel.setProperty(null, null)),
            ),
        ],
      ),
    );
  }
}

class const _MoreFooter({required final VisitsAgendaViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final agenda = viewModel.state.dataOrNull;
    if (agenda == null) return const SizedBox.shrink();
    final upcoming = viewModel.direction == AgendaDirection.upcoming;
    final last = DateTime(agenda.to.year, agenda.to.month, agenda.to.day - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Période affichée : du ${Formatters.dateLong(agenda.from)} '
          'au ${Formatters.dateLong(last)}.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.palette.textMuted),
        ),
        if (viewModel.moreFailure case final message?) ...[
          const SizedBox(height: AppSpacing.sm),
          InlineMessage(message: message),
        ],
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: AppButton(
            label: upcoming ? 'Voir plus loin' : 'Voir plus ancien',
            style: AppButtonStyle.outline,
            loading: viewModel.loadingMore,
            onPressed: () => unawaited(viewModel.loadMore()),
          ),
        ),
      ],
    );
  }
}
