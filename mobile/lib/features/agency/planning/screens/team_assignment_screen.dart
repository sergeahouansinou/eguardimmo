import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/planche/planche.dart';
import '../models/team_assignment.dart';
import '../planning_route_names.dart';
import '../viewmodels/team_detail_viewmodels.dart';
import '../widgets/planning_actions.dart';
import '../widgets/planning_body.dart';
import '../widgets/planning_formats.dart';
import '../widgets/planning_support.dart';
import '../widgets/team_detail_parts.dart';

class const TeamAssignmentScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamAssignmentViewModel>();
    final canWrite = canManagePlanning(context);
    final assignment = viewModel.state.dataOrNull;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Affectation'),
      body: viewModel.gone
          ? const GoneView(
              title: 'Affectation supprimée',
              message: 'Elle ne figure plus au planning.',
            )
          : PlanningBody<TeamAssignment>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.detail,
              builder: (context, assignment) =>
                  _Content(assignment: assignment, dock: canWrite),
            ),
      dock: viewModel.gone || assignment == null || !canWrite
          ? null
          : PlancheDock(
              primary: PlancheDockButton.outlineDanger(
                label: 'Supprimer l’affectation',
                icon: PlancheIcons.trash,
                onPressed: viewModel.busy
                    ? null
                    : () => unawaited(
                        confirmAndRun(
                          context,
                          action: viewModel.delete,
                          message: 'Supprimer cette affectation ? Cette action est irréversible.',
                          confirmLabel: 'Oui, supprimer',
                          icon: PlancheIcons.trash,
                          done: 'Affectation supprimée',
                          destructive: true,
                        ),
                      ),
              ),
            ),
    );
  }
}

class const _Content({
  required final TeamAssignment assignment,
  required final bool dock,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final service = assignment.service;
    final created = assignment.createdAt?.toLocal();
    return PlancheScroll(
      hasDock: dock,
      onRefresh: context.read<TeamAssignmentViewModel>().load,
      children: [
        TeamBarCard(
          children: [
            Row(
              spacing: 10,
              children: [
                PlancheAvatar(initials: assignment.collaborator.initials),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assignment.collaborator.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PlancheText.t1,
                      ),
                      Text(
                        PlanningFormats.longDay(assignment.onDate),
                        style: PlancheText.t2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        TeamFactsSection(
          title: 'Service',
          trailing: PlancheTextButton(
            label: 'Voir le service ›',
            onPressed: () => unawaited(
              Navigator.pushNamed<Object?>(
                context,
                PlanningRoutes.service,
                arguments: ResourceArgs(service.id),
              ),
            ),
          ),
          rows: [
            ('Nom', service.name),
            ('Horaires', service.hours),
            ('Type', service.type.label),
          ],
        ),
        TeamFactsSection(
          title: 'Affectation',
          rows: [
            ('Collaborateur', assignment.collaborator.label),
            ('Date', PlanningFormats.day(assignment.onDate)),
            ('Assignée par', assignment.assignedBy.label),
            if (created != null) ('Créée le', PlanningFormats.day(created)),
          ],
        ),
        if (assignment.notes != null)
          TeamTextSection(title: 'Notes', text: assignment.notes!),
      ],
    );
  }
}
