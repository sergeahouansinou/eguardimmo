import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/planche/planche.dart';
import '../models/team_service.dart';
import '../planning_route_names.dart';
import '../viewmodels/team_detail_viewmodels.dart';
import '../widgets/planning_actions.dart';
import '../widgets/planning_body.dart';
import '../widgets/planning_formats.dart';
import '../widgets/planning_support.dart';
import '../widgets/team_detail_parts.dart';
import '../widgets/team_tones.dart';

class const TeamServiceScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamServiceViewModel>();
    final canWrite = canManagePlanning(context);
    final service = viewModel.state.dataOrNull;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Service'),
      body: viewModel.gone
          ? const GoneView(
              title: 'Service supprimé',
              message: 'Ce service n’existe plus.',
            )
          : PlanningBody<TeamService>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.detail,
              builder: (context, service) =>
                  _Content(service: service, dock: canWrite),
            ),
      dock: viewModel.gone || service == null || !canWrite
          ? null
          : PlancheDock(
              primary: service.isDraft
                  ? PlancheDockButton.primary(
                      label: 'Publier le service',
                      icon: PlancheIcons.checkCircle,
                      loading: viewModel.busy,
                      onPressed: () => unawaited(
                        confirmAndRun(
                          context,
                          action: viewModel.publish,
                          message: 'Publier ce service ? Il sera visible par les collaborateurs.',
                          confirmLabel: 'Oui, continuer',
                          icon: PlancheIcons.checkCircle,
                          done: 'Service publié avec succès',
                        ),
                      ),
                    )
                  : null,
              end: [
                PlancheDockButton.text(
                  label: 'Supprimer le service',
                  icon: PlancheIcons.trash,
                  danger: true,
                  onPressed: viewModel.busy
                      ? null
                      : () => unawaited(
                          confirmAndRun(
                            context,
                            action: viewModel.delete,
                            message: 'Supprimer ce service ? Cette action est irréversible.',
                            confirmLabel: 'Oui, supprimer',
                            icon: PlancheIcons.trash,
                            done: 'Service supprimé',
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
  required final TeamService service,
  required final bool dock,
}) extends StatelessWidget {
  static const _days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

  @override
  Widget build(BuildContext context) {
    final created = service.createdAt?.toLocal();
    return PlancheScroll(
      hasDock: dock,
      onRefresh: context.read<TeamServiceViewModel>().load,
      children: [
        TeamBarCard(
          children: [
            Row(
              spacing: 6,
              children: [
                Expanded(
                  child: PlancheBadgeRow(
                    badges: [
                      PlancheBadge(
                        label: service.status.label,
                        tone: service.status.tone,
                      ),
                      PlancheBadge(
                        label: service.type.label,
                        tone: service.type.tone,
                      ),
                    ],
                  ),
                ),
                Text(service.reference, style: PlancheText.t3),
              ],
            ),
            TeamBarTitle(service.name),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PlancheSectionHeader(title: 'Informations'),
            PlancheCard(
              boxed: true,
              child: Column(
                children: [
                  PlancheKvr(label: 'Nom', value: service.name),
                  PlancheKvr(label: 'Horaires', value: service.hours),
                  PlancheKvr(
                    label: 'Couleur',
                    valueWidget: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: _color(service.color),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            service.color,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PlancheText.kvrValue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PlancheKvr(
                    label: 'Créé par',
                    value: service.createdBy.label,
                    divider: created != null,
                  ),
                  if (created != null)
                    PlancheKvr(
                      label: 'Créé le',
                      value: PlanningFormats.day(created),
                      divider: false,
                    ),
                ],
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PlancheSectionHeader(title: 'Récurrence'),
            PlancheCard(
              boxed: true,
              child: Column(
                spacing: 6,
                children: [
                  PlancheKvr(
                    label: 'Récurrent',
                    value: service.isRecurring ? 'Oui' : 'Non',
                    divider: false,
                  ),
                  Semantics(
                    label: 'Jours de récurrence',
                    child: Row(
                      spacing: 6,
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: _Day(
                              label: _days[i],
                              on: service.recurrenceDays.contains(i + 1),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (service.description != null)
          TeamTextSection(title: 'Description', text: service.description!),
        if (service.isDraft)
          const PlancheNote(
            text: 'Publiez ce service pour pouvoir y affecter des collaborateurs depuis le planning.',
          ),
        if (service.isPublished)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PlancheSectionHeader(
                title: 'Affectations (${service.assignmentsCount})',
              ),
              PlancheCard(
                boxed: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Text(
                      service.assignmentsCount == 0
                          ? 'Aucune affectation pour le moment.'
                          : '${service.assignmentsCount} affectation(s) au planning.',
                      style: PlancheText.t2,
                    ),
                    PlancheOutlineButton(
                      label: 'Affecter depuis le planning',
                      icon: PlancheIcons.calendarAdd,
                      onPressed: () => unawaited(
                        Navigator.pushNamed<Object?>(
                          context,
                          PlanningRoutes.team,
                          arguments: const ResourceArgs(''),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Color _color(String hex) =>
      Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}

class const _Day({required final String label, required final bool on})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? const Color(0x261A6F84) : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: FittedBox(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: on ? PlancheColors.accentDark : PlancheColors.muted,
          ),
        ),
      ),
    );
  }
}
