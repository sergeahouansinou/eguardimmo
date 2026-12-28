import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../contracts/contracts_route_names.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../models/supplier_detail.dart';
import '../models/supplier_profile.dart';
import '../viewmodels/supplier_detail_viewmodel.dart';
import '../widgets/supplier_detail_sections.dart';
import '../widgets/supplier_feedback.dart';

/// Planche 128 : fiche d'un fournisseur, coordonnées, conditions, activité,
/// contrats et changement de statut.
class const SupplierDetailScreen({super.key}) extends StatelessWidget {
  Future<void> _open(
    BuildContext context,
    SupplierDetailViewModel viewModel,
    String route, {
    Object? arguments,
  }) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (context.mounted) unawaited(viewModel.load());
  }

  Future<void> _suspend(
    BuildContext context,
    SupplierDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmSupplierAction(
      context,
      icon: PlancheIcons.pauseCircle,
      color: PlancheColors.warnDark,
      title: 'Suspendre ce fournisseur ?',
      message: 'Il ne pourra plus être choisi pour de nouvelles interventions.',
      confirmLabel: 'Oui, suspendre',
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.changeStatus(SupplierAction.suspend);
    if (!context.mounted) return;
    reportSupplierWrite(
      context,
      result,
      'Fournisseur suspendu',
      color: PlancheColors.warnDark,
    );
  }

  Future<void> _archive(
    BuildContext context,
    SupplierDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmSupplierAction(
      context,
      icon: PlancheIcons.archive,
      color: PlancheColors.error,
      title: 'Archiver ce fournisseur ?',
      message: 'Son historique est conservé. Un fournisseur archivé ne peut plus être réactivé.',
      confirmLabel: 'Oui, archiver',
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.changeStatus(SupplierAction.archive);
    if (!context.mounted) return;
    reportSupplierWrite(context, result, 'Fournisseur archivé');
  }

  Future<void> _reactivate(
    BuildContext context,
    SupplierDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmSupplierAction(
      context,
      icon: PlancheIcons.sync,
      color: PlancheColors.accent,
      confirmColor: PlancheColors.accentDark,
      title: 'Réactiver ce fournisseur ?',
      message: 'Il redeviendra disponible pour les interventions.',
      confirmLabel: 'Oui, réactiver',
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.changeStatus(SupplierAction.activate);
    if (!context.mounted) return;
    reportSupplierWrite(context, result, 'Fournisseur réactivé');
  }

  Widget? _dock(
    BuildContext context,
    SupplierDetailViewModel viewModel,
    SupplierProfile profile,
  ) {
    if (!canWriteSuppliers(context)) return null;
    final busy = viewModel.busy;
    if (profile.status == SupplierStatus.archived) return null;
    return PlancheDock(
      primary: profile.canActivate
          ? PlancheDockButton.primary(
              label: 'Réactiver',
              icon: PlancheIcons.sync,
              loading: busy,
              onPressed: busy
                  ? null
                  : () => unawaited(_reactivate(context, viewModel)),
            )
          : null,
      start: [
        if (profile.canSuspend)
          PlancheDockButton.text(
            label: 'Suspendre',
            icon: PlancheIcons.pauseCircle,
            onPressed: busy
                ? null
                : () => unawaited(_suspend(context, viewModel)),
          ),
      ],
      end: [
        if (profile.canArchive)
          PlancheDockButton.text(
            label: 'Archiver ce fournisseur',
            icon: PlancheIcons.archive,
            danger: true,
            onPressed: busy
                ? null
                : () => unawaited(_archive(context, viewModel)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupplierDetailViewModel>();
    final detail = viewModel.state.dataOrNull;
    final canWrite = canWriteSuppliers(context);
    final dock = detail == null
        ? null
        : _dock(context, viewModel, detail.profile);
    return PlanchePage(
      header: PlancheDetailHeader(
        title: 'Fournisseur',
        actions: [
          if (detail != null && canWrite && detail.profile.canEdit)
            PlancheHeaderAction(
              icon: PlancheIcons.edit,
              tooltip: 'Modifier le fournisseur',
              onPressed: () => unawaited(
                _open(
                  context,
                  viewModel,
                  RouteName.agencySupplierForm,
                  arguments: ItemArgs<SupplierProfile>(detail.profile),
                ),
              ),
            ),
        ],
      ),
      dock: dock,
      body: PlanningBody<SupplierDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, detail) => PlancheScroll(
          hasDock: dock != null,
          onRefresh: viewModel.load,
          children: [
            SupplierSummary(detail),
            const PlancheSectionHeader(title: 'Contact'),
            SupplierContactSection(detail.contact),
            const PlancheSectionHeader(title: 'Conditions'),
            SupplierConditions(detail.profile),
            PlancheSectionHeader(
              title: 'Interventions confiées',
              trailing: PlancheTextButton(
                label: 'Tout voir ›',
                onPressed: () => unawaited(
                  Navigator.pushNamed<Object?>(
                    context,
                    RouteName.agencyMaintenanceHome,
                  ),
                ),
              ),
            ),
            SupplierInterventionsSection(detail.interventions),
            const PlancheSectionHeader(title: 'Factures fournisseur'),
            SupplierInvoicesSection(detail.invoices),
            PlancheSectionHeader(
              title:
                  'Contrats (${detail.contracts.data?.length ?? detail.profile.contractsCount})',
              rule: false,
              trailing: canWrite && detail.profile.canEdit
                  ? PlancheHeaderAction(
                      icon: PlancheIcons.plus,
                      tooltip: 'Nouveau contrat',
                      accent: true,
                      onPressed: () => unawaited(
                        _open(
                          context,
                          viewModel,
                          ContractRoutes.form,
                          arguments: ItemArgs<SupplierProfile>(detail.profile),
                        ),
                      ),
                    )
                  : null,
            ),
            SupplierContractsSection(
              detail.contracts,
              onOpen: (contract) => unawaited(
                _open(
                  context,
                  viewModel,
                  ContractRoutes.detail,
                  arguments: ResourceArgs(contract.id),
                ),
              ),
            ),
            const PlancheSectionHeader(title: 'Statut du fournisseur'),
            const PlancheNote(
              text: 'Un fournisseur n’est jamais supprimé : l’archivage conserve ses interventions et ses factures.',
            ),
          ],
        ),
      ),
    );
  }
}
