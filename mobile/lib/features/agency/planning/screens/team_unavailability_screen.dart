import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/skeleton.dart';
import '../../shared/planche/planche.dart';
import '../models/team_unavailability.dart';
import '../viewmodels/team_detail_viewmodels.dart';
import '../widgets/planning_actions.dart';
import '../widgets/planning_body.dart';
import '../widgets/planning_formats.dart';
import '../widgets/planning_support.dart';
import '../widgets/team_detail_parts.dart';
import '../widgets/team_tones.dart';

class const TeamUnavailabilityScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamUnavailabilityViewModel>();
    final canWrite = canManagePlanning(context);
    final item = viewModel.state.dataOrNull;
    final pending = item != null && !item.isApproved && canWrite;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Indisponibilité'),
      body: viewModel.gone
          ? const GoneView(
              title: 'Indisponibilité supprimée',
              message: 'Elle ne figure plus au planning.',
            )
          : PlanningBody<TeamUnavailability>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.detail,
              builder: (context, item) => _Content(item: item, dock: pending),
            ),
      dock: viewModel.gone || !pending
          ? null
          : PlancheDock(
              primary: PlancheDockButton.primary(
                label: 'Approuver',
                icon: PlancheIcons.checkCircle,
                loading: viewModel.busy,
                onPressed: () => unawaited(
                  confirmAndRun(
                    context,
                    action: viewModel.approve,
                    message: 'Approuver cette indisponibilité ?',
                    confirmLabel: 'Oui, continuer',
                    icon: PlancheIcons.checkCircle,
                    done: 'Indisponibilité approuvée',
                  ),
                ),
              ),
              end: [
                PlancheDockButton.text(
                  label: 'Supprimer',
                  icon: PlancheIcons.trash,
                  danger: true,
                  onPressed: viewModel.busy
                      ? null
                      : () => unawaited(
                          confirmAndRun(
                            context,
                            action: viewModel.delete,
                            message: 'Supprimer cette indisponibilité ? Cette action est irréversible.',
                            confirmLabel: 'Oui, supprimer',
                            icon: PlancheIcons.trash,
                            done: 'Indisponibilité supprimée',
                            destructive: true,
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}

class const _Content({
  required final TeamUnavailability item,
  required final bool dock,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final created = item.createdAt?.toLocal();
    final approvedAt = item.approvedAt?.toLocal();
    return PlancheScroll(
      hasDock: dock,
      onRefresh: context.read<TeamUnavailabilityViewModel>().load,
      children: [
        TeamBarCard(
          children: [
            Row(
              spacing: 10,
              children: [
                PlancheAvatar(initials: item.collaborator.initials),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.collaborator.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PlancheText.t1,
                      ),
                      Text(
                        PlanningFormats.absence(item.days),
                        style: PlancheText.t2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            PlancheBadgeRow(
              badges: [
                PlancheBadge(label: item.type.label, tone: item.type.tone),
                PlancheBadge(
                  label: approvalLabel(approved: item.isApproved),
                  tone: approvalTone(approved: item.isApproved),
                ),
              ],
            ),
          ],
        ),
        TeamFactsSection(
          title: 'Informations',
          rows: [
            ('Collaborateur', item.collaborator.label),
            ('Type', item.type.label),
            ('Date de début', PlanningFormats.day(item.startOn)),
            ('Date de fin', PlanningFormats.day(item.endOn)),
            if (created != null) ('Créée le', PlanningFormats.day(created)),
          ],
        ),
        if (item.reason != null)
          TeamTextSection(title: 'Motif', text: item.reason!),
        if (item.isApproved) ...[
          TeamFactsSection(
            title: 'Approbation',
            rows: [
              ('Approuvée par', item.approvedBy?.label ?? 'Ancien membre'),
              if (approvedAt != null)
                ('Approuvée le', PlanningFormats.day(approvedAt)),
            ],
          ),
          const PlancheNote(
            text: 'Une indisponibilité approuvée est en lecture seule.',
          ),
        ],
      ],
    );
  }
}
