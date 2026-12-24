import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_commands.dart';
import '../../models/intervention_parts.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../viewmodels/request_detail_viewmodel.dart';
import '../widgets/request_comments.dart';
import '../widgets/request_decision_sheets.dart';
import '../widgets/request_detail_sections.dart';

/// Planche 120 : fiche d'une demande, décisions de l'équipe et commentaires.
class const RequestDetailScreen({super.key}) extends StatelessWidget {
  void _report(BuildContext context, WriteResult result, String success) {
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, success);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _qualify(
    BuildContext context,
    RequestDetailViewModel viewModel,
  ) async {
    final done = await showQualifySheet(context, viewModel.qualify);
    if (done == true && context.mounted) {
      showPlancheToast(context, 'Demande qualifiée');
    }
  }

  Future<void> _decline(
    BuildContext context,
    RequestDetailViewModel viewModel,
  ) async {
    final done = await showDeclineSheet(context, viewModel.decline);
    if (done == true && context.mounted) {
      showPlancheToast(context, 'Demande classée sans suite');
    }
  }

  Future<void> _cancel(
    BuildContext context,
    RequestDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmPlancheDialog(
      context,
      title: 'Confirmation',
      message: 'Annuler cette demande ?',
      confirmLabel: 'Oui, continuer',
      cancelLabel: 'Retour',
      destructive: true,
      textActions: true,
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.cancel();
    if (!context.mounted) return;
    _report(context, result, 'Statut mis à jour');
  }

  bool _tight(BuildContext context) =>
      MediaQuery.sizeOf(context).width /
          MediaQuery.textScalerOf(context).scale(1) <
      300;

  List<(String, bool, VoidCallback)> _secondary(
    BuildContext context,
    RequestDetailViewModel viewModel,
    InterventionStatus status,
  ) => [
    if (status == InterventionStatus.reported)
      (
        'Classer sans suite',
        false,
        () => unawaited(_decline(context, viewModel)),
      ),
    if (status == InterventionStatus.reported ||
        status == InterventionStatus.qualified)
      (
        'Annuler la demande',
        true,
        () => unawaited(_cancel(context, viewModel)),
      ),
  ];

  PlancheDockButton? _primary(
    BuildContext context,
    RequestDetailViewModel viewModel,
    RequestDetailData data,
  ) {
    final status = data.detail.status;
    if (status == InterventionStatus.reported) {
      return PlancheDockButton.primary(
        label: 'Qualifier la demande',
        onPressed: viewModel.busy
            ? null
            : () => unawaited(_qualify(context, viewModel)),
      );
    }
    if (status == InterventionStatus.declined ||
        status == InterventionStatus.cancelled) {
      return null;
    }
    return PlancheDockButton.primary(
      label: 'Ouvrir l’intervention',
      icon: PlancheIcons.wrench,
      onPressed: () => unawaited(
        Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyIntervention,
          arguments: ResourceArgs(data.detail.id),
        ).then((_) => viewModel.load()),
      ),
    );
  }

  Widget? _dock(
    BuildContext context,
    RequestDetailViewModel viewModel,
    RequestDetailData data,
  ) {
    final primary = _primary(context, viewModel, data);
    if (primary == null) return null;
    if (_tight(context)) return PlancheDock(primary: primary);
    final busy = viewModel.busy;
    final actions = _secondary(context, viewModel, data.detail.status);
    PlancheDockButton text((String, bool, VoidCallback) action) =>
        PlancheDockButton.text(
          label: action.$1,
          danger: action.$2,
          onPressed: busy ? null : action.$3,
        );
    return PlancheDock(
      start: [for (final action in actions.where((a) => !a.$2)) text(action)],
      primary: primary,
      end: [for (final action in actions.where((a) => a.$2)) text(action)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RequestDetailViewModel>();
    final canManage = canManagePlanning(context);
    final data = viewModel.state.dataOrNull;
    final dock = canManage && data != null
        ? _dock(context, viewModel, data)
        : null;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Détail demande'),
      dock: dock,
      body: PlanningBody<RequestDetailData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, data) {
          final detail = data.detail;
          final closed =
              detail.status == InterventionStatus.declined ||
              detail.status == InterventionStatus.cancelled;
          return PlancheScroll(
            hasDock: dock != null,
            onRefresh: viewModel.load,
            children: [
              RequestSummary(detail, nature: data.natureLabel),
              const PlancheSectionHeader(title: 'Informations'),
              RequestInfo(detail),
              if (detail.tenants.isNotEmpty) ...[
                const PlancheSectionHeader(title: 'Locataire'),
                RequestTenants(detail.tenants),
              ],
              const PlancheSectionHeader(title: 'Affectation'),
              RequestAssignment(detail),
              PlancheSectionHeader(
                title:
                    'Commentaires (${detail.events.where((e) => e.kind == EventKind.comment).length})',
              ),
              RequestComments(
                events: detail.events,
                onSend: canManage
                    ? (text, tenantVisible) => viewModel.comment(
                        CommentCommand(
                          text: text,
                          visibleToTenant: tenantVisible,
                        ),
                      )
                    : null,
              ),
              if (closed) RequestClosingNote(detail),
              if (dock != null && canManage && _tight(context))
                for (final action in _secondary(
                  context,
                  viewModel,
                  detail.status,
                ))
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PlancheTextButton(
                      label: action.$1,
                      danger: action.$2,
                      onPressed: viewModel.busy ? null : action.$3,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
