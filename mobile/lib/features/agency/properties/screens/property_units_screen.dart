import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../../units/viewmodels/units_home_viewmodel.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/drafts.dart';
import '../models/lot_args.dart';
import '../models/lot_unit_status.dart';
import '../models/rights.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import '../widgets/lot_controls.dart';
import '../widgets/lot_dialog.dart';
import '../widgets/lot_icons.dart';
import '../widgets/lot_sheet.dart';
import '../widgets/lot_toast.dart';
import '../widgets/lot_unit_card.dart';

enum _MenuAction() {
  edit,
  photos,
  archive,
  restore,
}

class const PropertyUnitsScreen({super.key}) extends StatefulWidget {
  @override
  State<PropertyUnitsScreen> createState() => _PropertyUnitsScreenState();
}

class _PropertyUnitsScreenState() extends State<PropertyUnitsScreen> {
  String _query = '';
  LotUnitsScope _scope = LotUnitsScope.all;

  Future<void> _create(UnitList data, String? propertyId) async {
    final list = context.read<UnitListViewModel>();
    final first = data.rows.isEmpty ? null : data.rows.first.unit;
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitForm,
      arguments: UnitFormArgs(
        propertyId: propertyId,
        propertyName: first?.propertyName,
      ),
    );
    if (mounted) unawaited(list.load());
  }

  Future<void> _edit(UnitRow row) async {
    final list = context.read<UnitListViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitForm,
      arguments: UnitFormArgs(unitId: row.unit.id),
    );
    if (mounted) unawaited(list.load());
  }

  Future<void> _photos(UnitRow row) async {
    final list = context.read<UnitListViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitImages,
      arguments: UnitImagesArgs(row.unit.id, reference: row.unit.reference),
    );
    if (mounted) unawaited(list.load());
  }

  Future<void> _menu(UnitRow row, bool canWrite, List<UnitRow> all) async {
    final status = LotUnitStatus.of(row);
    final locked = !row.unit.isArchived && (status?.isLive ?? false);
    final archived = row.unit.isArchived;
    final action = await showLotSheet<_MenuAction>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LotSheetTitle(row.unit.reference),
          if (canWrite)
            LotMenuRow(
              icon: LotIcons.edit,
              label: 'Modifier l’unité',
              onTap: () => Navigator.of(sheet).pop(_MenuAction.edit),
            ),
          LotMenuRow(
            icon: LotIcons.camera,
            label: 'Gérer les photos',
            onTap: () => Navigator.of(sheet).pop(_MenuAction.photos),
          ),
          if (canWrite)
            LotMenuRow(
              icon: locked
                  ? LotIcons.lock
                  : archived
                  ? LotIcons.restore
                  : LotIcons.archive,
              label: archived ? 'Restaurer le lot' : 'Archiver le lot',
              hint: locked ? 'Impossible : un bail actif y est rattaché' : null,
              locked: locked,
              onTap: () => Navigator.of(sheet)
                  .pop(archived ? _MenuAction.restore : _MenuAction.archive),
            ),
          LotMenuRow(
            icon: AgIcons.close,
            label: 'Fermer',
            muted: true,
            onTap: () => Navigator.of(sheet).pop(),
          ),
        ],
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _MenuAction.edit:
        await _edit(row);
      case _MenuAction.photos:
        await _photos(row);
      case _MenuAction.archive || _MenuAction.restore:
        await _toggleArchive(row, all, locked: locked);
    }
  }

  Future<void> _toggleArchive(
    UnitRow row,
    List<UnitRow> all, {
    required bool locked,
  }) async {
    final model = context.read<UnitsHomeViewModel>();
    final list = context.read<UnitListViewModel>();
    final archived = row.unit.isArchived;
    if (locked) {
      showLotToast(
        context,
        '${row.unit.reference} est occupé : un bail actif y est rattaché. Enregistrez le départ du locataire avant de l’archiver.',
        error: true,
      );
      return;
    }
    if (!archived) {
      final confirmed = await showLotDialog(
        context,
        title: 'Attention',
        icon: LotIcons.alert,
        tone: AgColors.error,
        message:
            'Archiver le lot « ${row.unit.reference} » ? Il disparaît des listes mais reste dans l’historique des baux et des quittances. Vous pourrez le restaurer.',
        cancelLabel: 'Non',
        confirmLabel: 'Oui, archiver',
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }
    final result = await model.toggleArchive(row, all);
    if (!mounted) return;
    if (result.error) {
      showLotToast(context, result.message, error: true);
      return;
    }
    showLotToast(
      context,
      archived ? 'Lot restauré avec succès' : 'Lot archivé avec succès',
    );
    unawaited(list.load());
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<UnitListViewModel>();
    final canWrite =
        context
            .watch<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final data = list.state.dataOrNull;
    final active = data?.rows.where((r) => !r.unit.isArchived).length;
    return AgSubPage(
      title: 'Unités',
      actions: [
        if (canWrite && data != null)
          AgIconAction(
            icon: AgIcons.add,
            tooltip: 'Nouvelle unité',
            onPressed: () => _create(data, list.propertyId),
          ),
        if (active != null)
          LotCountText('$active ${active > 1 ? 'unités' : 'unité'}'),
      ],
      body: RefreshIndicator(
        onRefresh: list.load,
        child: AsyncBody<UnitList>(
          state: list.state,
          onRetry: list.load,
          skeleton: SkeletonKind.list,
          builder: (context, data) {
            final shown = [
              for (final row in data.rows)
                if (_scope.matches(row, _query)) row,
            ];
            final content = ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
              children: [
                if (data.occupancyNotice case final notice?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(notice, style: AgText.small),
                  ),
                if (shown.isEmpty)
                  const AgEmpty(
                    title: 'Aucune unité pour cette propriété',
                    message: 'Modifiez votre recherche ou le filtre.',
                    icon: LotIcons.lots,
                  )
                else
                  AgRegistre(
                    children: [
                      for (final row in shown)
                        LotUnitCard(
                          key: ValueKey(row.unit.id),
                          row: row,
                          all: data.rows,
                          organization: list.organization,
                          onOpen: () => _edit(row),
                          onMenu: () => _menu(row, canWrite, data.rows),
                          onPhotos: () => _photos(row),
                        ),
                    ],
                  ),
              ],
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: AgSearchField(
                          hint: 'Nom ou référence…',
                          semanticLabel: 'Rechercher une unité',
                          onChanged: (value) => setState(() => _query = value),
                        ),
                      ),
                      AgStatusSelect(
                        label: 'Filtrer par statut',
                        options: [
                          for (final s in LotUnitsScope.values) s.label,
                        ],
                        selected: _scope.index,
                        onSelected: (i) =>
                            setState(() => _scope = LotUnitsScope.values[i]),
                      ),
                    ],
                  ),
                ),
                Expanded(child: content),
              ],
            );
          },
        ),
      ),
    );
  }
}
