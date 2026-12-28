import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/initials.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../inspections_route_names.dart';
import '../models/inspection.dart';
import '../models/inspection_detail.dart';
import '../models/inspection_element.dart';
import '../models/inspection_row.dart';
import '../viewmodels/inspection_detail_viewmodel.dart';
import '../widgets/inspection_badges.dart';
import '../widgets/inspection_docks.dart';
import '../widgets/inspection_element_rows.dart';
import '../widgets/inspection_organization.dart';

/// Planche 107 : fiche d'un état des lieux, éléments inspectés par pièce.
class const InspectionDetailScreen({super.key}) extends StatelessWidget {
  Future<void> _open(
    BuildContext context,
    InspectionDetailViewModel viewModel,
    String route,
    String id, {
    int tab = 0,
  }) async {
    await Navigator.pushNamed<Object?>(
      context,
      route,
      arguments: ResourceArgs(id, tab: tab),
    );
    if (context.mounted) await viewModel.load();
  }

  Future<void> _publish(
    BuildContext context,
    InspectionDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmPlancheDialog(
      context,
      title: 'Publier au locataire',
      message: 'Le locataire sera notifié et pourra ajouter des remarques.',
      confirmLabel: 'Oui, publier',
      icon: PlancheIcons.send,
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.publish();
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(
          context,
          'État des lieux publié : le locataire est notifié',
        );
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Widget? _dock(
    BuildContext context,
    InspectionDetailViewModel viewModel,
    Inspection inspection,
    bool canManage,
  ) {
    void preview() =>
        _open(context, viewModel, InspectionRoutes.report, inspection.id);
    if (inspection.isInProgress) {
      if (!canManage) return null;
      return InspectionSepDock(
        previewLabel: 'Aperçu du rapport',
        onPreview: preview,
        label: 'Clôturer et signer',
        icon: PlancheIcons.signature,
        onPressed: () => _open(
          context,
          viewModel,
          InspectionRoutes.signature,
          inspection.id,
        ),
      );
    }
    if (inspection.status == InspectionStatus.recorded && canManage) {
      return InspectionSepDock(
        previewLabel: 'Voir le rapport',
        onPreview: preview,
        label: 'Publier au locataire',
        icon: PlancheIcons.send,
        loading: viewModel.busy,
        onPressed: viewModel.busy ? null : () => _publish(context, viewModel),
      );
    }
    return PlancheDock(
      primary: PlancheDockButton.primary(
        label: 'Voir le rapport',
        icon: PlancheIcons.document,
        onPressed: preview,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionDetailViewModel>();
    final canManage = canManagePlanning(context);
    final organization = context.watch<InspectionOrganization>().id;
    final detail = viewModel.state.dataOrNull;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Détail de l’état des lieux'),
      dock: detail == null
          ? null
          : _dock(context, viewModel, detail.inspection, canManage),
      body: PlanningBody<InspectionDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, detail) {
          final inspection = detail.inspection;
          final visible = detail.elementsOf(viewModel.filter);
          final zones = [
            for (final zone in {for (final e in visible) e.zone}) zone,
          ];
          return PlancheScroll(
            hasDock: true,
            onRefresh: viewModel.load,
            children: [
              _Summary(detail),
              PlancheSectionHeader(
                title: 'Éléments inspectés',
                trailing: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    PlancheStatusFilter<ElementCondition?>(
                      compact: true,
                      options: [
                        PlancheFilterOption(
                          value: null,
                          label: 'Tous',
                          count: detail.count(null),
                        ),
                        for (final condition in ElementCondition.values)
                          PlancheFilterOption(
                            value: condition,
                            label: condition.label,
                            count: detail.count(condition),
                          ),
                      ],
                      selected: viewModel.filter,
                      isSet: viewModel.filter != null,
                      onSelected: viewModel.selectFilter,
                    ),
                    if (inspection.isInProgress && canManage)
                      PlancheHeaderAction(
                        icon: PlancheIcons.plus,
                        tooltip: 'Ajouter',
                        accent: true,
                        onPressed: () => _open(
                          context,
                          viewModel,
                          InspectionRoutes.element,
                          inspection.id,
                        ),
                      ),
                  ],
                ),
              ),
              if (visible.isEmpty)
                const PlancheEmpty(
                  title: 'Aucun élément dans cette catégorie',
                  message: 'Choisissez un autre statut.',
                  icon: PlancheIcons.bed,
                )
              else
                for (final zone in zones)
                  InspectionZoneGroup(
                    organization: organization,
                    zone: zone,
                    elements: [
                      for (final e in visible)
                        if (e.zone == zone) e,
                    ],
                  ),
            ],
          );
        },
      ),
    );
  }
}

class const _Summary(final InspectionDetail detail) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inspection = detail.inspection;
    final row = detail.context;
    final tenant = row?.tenants.firstOrNull;
    return PlancheCard(
      boxed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: PlancheBadgeRow(
                  badges: [
                    inspectionKindBadge(inspection.kind),
                    inspectionStatusBadge(inspection.status),
                  ],
                ),
              ),
              Text(inspection.countLabel, style: PlancheText.t3),
            ],
          ),
          Row(
            spacing: 10,
            children: [
              const PlancheThumb(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      detail.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t1.copyWith(fontSize: 15),
                    ),
                    Text(
                      [
                        if (row?.unitReference case final unit?) 'Unité $unit',
                        inspection.reference,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t2,
                    ),
                    if (row?.addressLine case final address?)
                      PlancheMeta(
                        text: address,
                        icon: PlancheIcons.pin,
                        color: PlancheColors.text2,
                      ),
                  ],
                ),
              ),
            ],
          ),
          Divider(height: 1, color: PlancheColors.line),
          if (tenant != null)
            _TenantRow(tenant: tenant, leaseReference: row!.leaseReference),
          if (tenant != null) Divider(height: 1, color: PlancheColors.line),
          Column(
            children: [
              PlancheKvr(
                label: 'Date de réalisation',
                value: Formatters.dateLong(inspection.performedOn),
              ),
              PlancheKvr(
                label: 'Réalisé par',
                value: inspection.performer.label,
              ),
              PlancheKvr(label: 'Créé par', value: row?.recordedBy ?? '—'),
              PlancheKvr(
                label: 'Pièces inspectées',
                value: '${inspection.zones.length}',
                divider: false,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class const _TenantRow({
  required final InspectionTenant tenant,
  required final String leaseReference,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${tenant.name}, bail $leaseReference, locataire',
    excludeSemantics: true,
    child: InkWell(
      onTap: () => Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyTenant,
        arguments: ResourceArgs(tenant.id),
      ),
      child: Row(
        spacing: 10,
        children: [
          PlancheAvatar(initials: initialsOf(tenant.name), small: true),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tenant.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlancheText.t1.copyWith(fontSize: 13),
                ),
                Text('Bail $leaseReference · locataire', style: PlancheText.t3),
              ],
            ),
          ),
          ExcludeSemantics(
            child: Icon(
              PlancheIcons.chevron,
              size: 16,
              color: PlancheColors.chevron,
            ),
          ),
        ],
      ),
    ),
  );
}
