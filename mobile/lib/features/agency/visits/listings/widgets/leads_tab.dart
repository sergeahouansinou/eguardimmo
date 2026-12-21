import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../display/visits_display_specs.dart';
import '../../models/visit_form_args.dart';
import '../../widgets/paged_display_list.dart';
import '../models/lead.dart';
import '../viewmodels/leads_viewmodel.dart';
import 'lead_sheet.dart';
import 'lead_tiles.dart';

class const LeadsTab({
  super.key,
  required final LeadsViewModel viewModel,
  required final DateTime Function() now,
  required final VoidCallback onVisitCreated,
}) extends StatefulWidget {
  @override
  State<LeadsTab> createState() => _LeadsTabState();
}

class _LeadsTabState() extends State<LeadsTab> {
  late final ListDisplayController<Lead> _display = ListDisplayController(
    leadsDisplay,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_display.load());
    if (widget.viewModel.state.dataOrNull == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(widget.viewModel.load());
      });
    }
  }

  @override
  void dispose() {
    _display.dispose();
    super.dispose();
  }

  Future<void> _open(Lead lead) async {
    final outcome = await showLeadSheet(
      context,
      lead: lead,
      viewModel: widget.viewModel,
    );
    if (outcome == null || !mounted) return;
    switch (outcome.action) {
      case LeadAction.plan:
        final created = await Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyVisitForm,
          arguments: VisitFormArgs(
            prefill: VisitPrefill(
              leadId: outcome.lead.id,
              prospectName: outcome.lead.requesterName,
              notes: _notes(outcome.lead),
            ),
          ),
        );
        if (created == true && mounted) {
          widget.onVisitCreated();
          await widget.viewModel.load();
        }
      case LeadAction.openVisit:
        final eventId = outcome.lead.eventId;
        if (eventId != null) {
          await Navigator.pushNamed<Object?>(
            context,
            RouteName.agencyVisit,
            arguments: ResourceArgs(eventId),
          );
        }
      case LeadAction.openListing:
        await Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyListingItem,
          arguments: ResourceArgs(outcome.lead.listingId),
        );
    }
  }

  static String _notes(Lead lead) {
    final text =
        'Demande reçue sur « ${lead.listingName} » : créneau souhaité '
        '${lead.requestedSlot}.';
    return text.length <= 1000 ? text : text.substring(0, 1000);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => PagedDisplayList<Lead>(
        controller: _display,
        state: viewModel.state.map((list) => list.items),
        onRefresh: viewModel.load,
        emptyMessage: viewModel.filter == LeadFilter.all
            ? 'Aucune demande de visite reçue pour le moment.'
            : 'Aucune demande dans cette catégorie.',
        noMatchMessage: 'Aucune demande ne correspond à ces critères.',
        top: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.md,
            AppSpacing.screenGutter,
            0,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final filter in LeadFilter.values)
                AppChoiceChip(
                  label: filter.label,
                  selected: filter == viewModel.filter,
                  onSelected: () => unawaited(viewModel.select(filter)),
                ),
            ],
          ),
        ),
        footer: _footer(viewModel),
        itemBuilder: (context, lead, mode) => LeadTile(
          lead: lead,
          mode: mode,
          now: widget.now(),
          onTap: () => unawaited(_open(lead)),
        ),
      ),
    );
  }

  Widget? _footer(LeadsViewModel viewModel) {
    final data = viewModel.state.dataOrNull;
    if (data == null || (!data.hasMore && viewModel.moreFailure == null)) {
      return null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.moreFailure case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.sm),
        ],
        Center(
          child: AppButton(
            label: 'Charger plus',
            style: AppButtonStyle.outline,
            loading: viewModel.loadingMore,
            onPressed: () => unawaited(viewModel.loadMore()),
          ),
        ),
      ],
    );
  }
}
