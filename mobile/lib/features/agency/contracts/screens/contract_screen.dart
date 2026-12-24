import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../../suppliers/widgets/supplier_feedback.dart';
import '../contracts_route_names.dart';
import '../models/supplier_contract.dart';
import '../viewmodels/contract_detail_viewmodel.dart';
import '../widgets/contract_detail_sections.dart';

/// Planche 130 : fiche d'un contrat fournisseur, activation, résiliation et
/// suppression d'un brouillon.
class const ContractScreen({super.key}) extends StatelessWidget {
  Future<void> _activate(
    BuildContext context,
    ContractDetailViewModel viewModel,
  ) async {
    final result = await viewModel.activate();
    if (!context.mounted) return;
    reportSupplierWrite(context, result, 'Contrat activé');
  }

  Future<void> _terminate(
    BuildContext context,
    ContractDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmSupplierAction(
      context,
      icon: PlancheIcons.warning,
      color: PlancheColors.warnDark,
      title: 'Résilier ce contrat ?',
      message: 'Cette action changera son statut.',
      confirmLabel: 'Oui, résilier',
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.terminate();
    if (!context.mounted) return;
    reportSupplierWrite(
      context,
      result,
      'Contrat résilié',
      color: PlancheColors.warnDark,
    );
  }

  Future<void> _delete(
    BuildContext context,
    ContractDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmSupplierAction(
      context,
      icon: PlancheIcons.trash,
      color: PlancheColors.error,
      title: 'Supprimer ce contrat ?',
      message: 'Cette action est irréversible.',
      confirmLabel: 'Oui, supprimer',
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.delete();
    if (!context.mounted) return;
    reportSupplierWrite(context, result, 'Contrat supprimé');
  }

  Future<void> _edit(
    BuildContext context,
    ContractDetailViewModel viewModel,
    SupplierContract contract,
  ) async {
    await Navigator.pushNamed<Object?>(
      context,
      ContractRoutes.form,
      arguments: ItemArgs<SupplierContract>(contract),
    );
    if (context.mounted) unawaited(viewModel.load());
  }

  Widget? _dock(
    BuildContext context,
    ContractDetailViewModel viewModel,
    SupplierContract contract,
  ) {
    if (!canWriteSuppliers(context)) return null;
    final busy = viewModel.busy;
    if (contract.isDraft) {
      return PlancheDock(
        primary: PlancheDockButton.primary(
          label: 'Activer le contrat',
          icon: PlancheIcons.checkCircle,
          loading: busy,
          onPressed: busy
              ? null
              : () => unawaited(_activate(context, viewModel)),
        ),
        end: [
          PlancheDockButton.text(
            label: 'Supprimer le contrat',
            icon: PlancheIcons.trash,
            danger: true,
            onPressed: busy
                ? null
                : () => unawaited(_delete(context, viewModel)),
          ),
        ],
      );
    }
    if (contract.isActive) {
      return PlancheDock(
        primary: PlancheDockButton.primary(
          label: 'Résilier le contrat',
          icon: PlancheIcons.close,
          color: PlancheColors.warnDark,
          loading: busy,
          onPressed: busy
              ? null
              : () => unawaited(_terminate(context, viewModel)),
        ),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ContractDetailViewModel>();
    final contract = viewModel.state.dataOrNull;
    final canWrite = canWriteSuppliers(context);
    final dock = contract == null || viewModel.deleted
        ? null
        : _dock(context, viewModel, contract);
    return PlanchePage(
      header: PlancheDetailHeader(
        title: 'Contrat',
        actions: [
          if (contract != null &&
              !viewModel.deleted &&
              canWrite &&
              contract.canEdit)
            PlancheHeaderAction(
              icon: PlancheIcons.edit,
              tooltip: 'Modifier le contrat',
              onPressed: () => unawaited(_edit(context, viewModel, contract)),
            ),
        ],
      ),
      dock: dock,
      body: viewModel.deleted
          ? PlancheScroll(
              children: [
                PlancheEmpty(
                  title: 'Contrat supprimé',
                  message: 'Ce brouillon n’existe plus.',
                  icon: PlancheIcons.trash,
                  action: PlancheTextButton(
                    label: 'Retour aux contrats',
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            )
          : PlanningBody<SupplierContract>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.detail,
              builder: (context, contract) => PlancheScroll(
                hasDock: dock != null,
                onRefresh: viewModel.load,
                children: [
                  ContractSummary(contract),
                  const PlancheSectionHeader(title: 'Montant'),
                  ContractAmount(contract),
                  const PlancheSectionHeader(title: 'Période'),
                  ContractPeriod(contract),
                  const PlancheSectionHeader(title: 'Détails'),
                  ContractDetails(contract),
                  if (contract.description != null) ...[
                    const PlancheSectionHeader(title: 'Description'),
                    PlancheCard(
                      child: Text(contract.description!, style: PlancheText.t2),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
