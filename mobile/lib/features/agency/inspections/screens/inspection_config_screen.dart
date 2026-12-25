import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection_catalog.dart';
import '../viewmodels/inspection_config_viewmodel.dart';
import '../widgets/inspection_catalog_dialog.dart';

/// Planche 111 : zones et types d'éléments proposés à la saisie. Le catalogue
/// de base est en lecture seule ; les entrées de l'agence se modifient.
class const InspectionConfigScreen({super.key}) extends StatelessWidget {
  Future<void> _edit(
    BuildContext context,
    InspectionConfigViewModel viewModel, {
    CatalogEntry? entry,
  }) async {
    final zone = viewModel.kind == CatalogKind.zone;
    final input = await showCatalogDialog(
      context,
      title: entry == null
          ? (zone ? 'Nouvelle zone' : 'Nouveau type')
          : (zone ? 'Modifier la zone' : 'Modifier le type'),
      namePlaceholder: zone
          ? 'Ex : Chambre 4, Terrasse…'
          : 'Ex : Rideau, Ventilateur…',
      confirmLabel: entry == null ? 'Créer' : 'Modifier',
      initialName: entry?.name ?? '',
      initialFloor: entry?.floor == null ? '' : '${entry!.floor}',
      withFloor: zone,
      showNameError: true,
    );
    if (input == null || !context.mounted) return;
    final result = await viewModel.save(
      name: input.name,
      floorText: input.floor,
      editing: entry,
    );
    if (!context.mounted) return;
    _report(
      context,
      result,
      zone
          ? 'Zone « ${input.name} » ${entry == null ? 'créée' : 'modifiée'}'
          : 'Type « ${input.name} » ${entry == null ? 'créé' : 'modifié'}',
    );
  }

  Future<void> _delete(
    BuildContext context,
    InspectionConfigViewModel viewModel,
    CatalogEntry entry,
  ) async {
    final zone = viewModel.kind == CatalogKind.zone;
    final confirmed = await confirmPlancheDialog(
      context,
      title: 'Attention',
      message:
          'Voulez-vous vraiment supprimer ${zone ? 'la zone' : 'le type'} '
          '« ${entry.name} » ?',
      confirmLabel: 'Oui, supprimer',
      destructive: true,
      textActions: true,
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.remove(entry);
    if (!context.mounted) return;
    _report(context, result, zone ? 'Zone supprimée' : 'Type supprimé');
  }

  void _report(BuildContext context, WriteResult result, String success) {
    switch (result) {
      case WriteDone():
        showPlancheToast(context, success);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionConfigViewModel>();
    final canManage = canManagePlanning(context);
    final zone = viewModel.kind == CatalogKind.zone;
    return PlanchePage(
      header: PlancheDetailHeader(
        title: 'Configuration',
        actions: [
          if (canManage)
            PlancheHeaderAction(
              icon: PlancheIcons.plus,
              tooltip: 'Ajouter',
              accent: true,
              onPressed: viewModel.busy
                  ? null
                  : () => _edit(context, viewModel),
            ),
        ],
      ),
      filters: PlancheTabs(
        labels: const ['Zones / Pièces', 'Types d’éléments'],
        selectedIndex: viewModel.kind.index,
        onChanged: (index) => viewModel.selectKind(CatalogKind.values[index]),
      ),
      body: PlanningBody<InspectionCatalogs>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, catalogs) {
          final entries = viewModel.entries(catalogs);
          return PlancheScroll(
            onRefresh: viewModel.load,
            children: [
              PlancheNote(
                text: zone
                    ? 'Les zones proposées à la saisie d’un élément. Les zones système ne se modifient pas.'
                    : 'Les types d’éléments proposés à la saisie. Les types système ne se modifient pas.',
                icon: PlancheIcons.info,
              ),
              if (entries.isEmpty)
                PlancheEmpty(
                  title: zone
                      ? 'Aucune zone disponible'
                      : 'Aucun type disponible',
                  message: '',
                  icon: PlancheIcons.cube,
                )
              else
                PlancheRegister(
                  children: [
                    for (final entry in entries)
                      PlancheListItem(
                        title: entry.name,
                        subtitle: zone ? entry.floorText : 'Type d’élément',
                        icon: zone ? PlancheIcons.bed : PlancheIcons.cube,
                        trailing: entry.system
                            ? Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Text(
                                  'Système',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: PlancheColors.muted,
                                  ),
                                ),
                              )
                            : canManage
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _RowAction(
                                    icon: PlancheIcons.edit,
                                    tooltip: 'Modifier ${entry.name}',
                                    color: PlancheColors.accentDark,
                                    onPressed: () =>
                                        _edit(context, viewModel, entry: entry),
                                  ),
                                  _RowAction(
                                    icon: PlancheIcons.trash,
                                    tooltip: 'Supprimer ${entry.name}',
                                    color: PlancheColors.error,
                                    onPressed: () =>
                                        _delete(context, viewModel, entry),
                                  ),
                                ],
                              )
                            : null,
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class const _RowAction({
  required final IconData icon,
  required final String tooltip,
  required final Color color,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox.square(
          dimension: PlancheLayout.control,
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    ),
  );
}
