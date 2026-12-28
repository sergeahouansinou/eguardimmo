import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/media/media_paths.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/async_body.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_pages.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/drafts.dart';
import '../models/rights.dart';
import '../services/catalog_service.dart';
import '../services/ownerships_service.dart';
import '../services/units_service.dart';
import '../viewmodels/lot_bulk_creator.dart';
import '../viewmodels/property_occupancy.dart';
import '../viewmodels/property_viewmodel.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import '../widgets/lot_async_section.dart';
import '../widgets/lot_bulk_dialog.dart';
import '../widgets/lot_icons.dart';
import '../widgets/lot_tabs.dart';
import '../widgets/lot_toast.dart';
import '../widgets/property_hero.dart';
import '../widgets/property_occupancy_tab.dart';
import '../widgets/property_overview_tab.dart';
import '../widgets/property_owners_tab.dart';
import '../widgets/property_units_tab.dart';

class const PropertyScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  static const tabs = ['Aperçu', 'Occupation', 'Lots', 'Propriétaires'];

  @override
  State<PropertyScreen> createState() => _PropertyScreenState();
}

class _PropertyScreenState() extends State<PropertyScreen> {
  late int _tab = widget.initialTab.clamp(0, PropertyScreen.tabs.length - 1);
  bool _creating = false;

  Future<void> _refresh() async {
    final access = context.read<AgencyAccessViewModel>();
    await Future.wait([
      context.read<PropertyViewModel>().load(),
      context.read<UnitListViewModel>().load(),
      context.read<PropertyContactsViewModel>().load(),
      access.load(),
    ]);
  }

  Future<void> _edit(String id) async {
    final viewModel = context.read<PropertyViewModel>();
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPropertyForm,
      arguments: PropertyFormArgs(propertyId: id),
    );
    if (saved != null && mounted) unawaited(viewModel.load());
  }

  Future<void> _restore() async {
    final outcome = await context.read<PropertyViewModel>().restore();
    if (!mounted) return;
    switch (outcome) {
      case WriteSaved():
        showLotToast(context, 'Bien restauré avec succès');
      case WriteRejected(:final message):
        showLotToast(context, message, error: true);
      case WriteSkipped():
        break;
    }
  }

  Future<void> _bulk(String propertyId) async {
    final units = context.read<UnitListViewModel>();
    final property = context.read<PropertyViewModel>();
    final creator = LotBulkCreator(
      context.read<UnitsService>(),
      context.read<CatalogService>(),
      units.organization,
      propertyId,
    );
    final references = [
      for (final row in units.state.dataOrNull?.rows ?? const <UnitRow>[])
        row.unit.reference,
    ];
    final count = await showLotBulkDialog(context, references: references);
    if (count == null || !mounted) return;
    setState(() => _creating = true);
    try {
      final result = await creator.create(count, references);
      if (!mounted) return;
      final error = result.error;
      if (error == null) {
        showLotToast(context, '${result.created} lot(s) créé(s)');
      } else {
        showLotToast(
          context,
          result.created == 0
              ? error
              : '${result.created} lot(s) créé(s) sur $count. $error',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
      unawaited(units.load());
      unawaited(property.load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PropertyViewModel>();
    final units = context.watch<UnitListViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final canWrite = access.state.dataOrNull?.canEditProperties ?? false;
    final page = viewModel.state.dataOrNull;
    return AgSubPage(
      title: 'Détails',
      actions: [
        if (page != null && canWrite)
          AgIconAction(
            icon: LotIcons.edit,
            tooltip: 'Modifier le bien',
            onPressed: () => _edit(page.detail.id),
          ),
      ],
      body: AsyncBody<PropertyPage>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, page) {
          final list = units.state.dataOrNull;
          final rows = [
            for (final row in list?.rows ?? const <UnitRow>[])
              if (!row.unit.isArchived) row,
          ];
          final occupancy = PropertyOccupancy.of(rows, DateTime.now());
          final cover = coverUnit(rows);
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                PropertyHero(
                  name: page.detail.name,
                  coverPath: cover == null
                      ? null
                      : MediaPaths.unitPhoto(
                          units.organization,
                          cover.id,
                          cover.coverPhotoId!,
                        ),
                  photoCount: occupancy.photos,
                  badges: [
                    if (page.detail.isArchived) ('Archivé', true),
                    if (occupancy.heroLabel case final label?) (label, false),
                  ],
                  onOpenGallery: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.agencyPropertyGallery,
                    arguments: ResourceArgs(page.detail.id),
                  ),
                ),
                LotTabs(
                  labels: PropertyScreen.tabs,
                  selected: _tab,
                  onSelected: (index) => setState(() => _tab = index),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: switch (_tab) {
                    1 => LotAsyncSection<UnitList>(
                      state: units.state,
                      onRetry: units.load,
                      builder: (context, _) => PropertyOccupancyTab(occupancy),
                    ),
                    2 => LotAsyncSection<UnitList>(
                      state: units.state,
                      onRetry: units.load,
                      builder: (context, _) => PropertyUnitsTab(
                        propertyId: page.detail.id,
                        rows: rows,
                        canCreate:
                            canWrite && !page.detail.isArchived && !_creating,
                        onBulk: () => _bulk(page.detail.id),
                      ),
                    ),
                    3 => ChangeNotifierProvider(
                      key: ValueKey(
                        'proprietaires-${rows.map((r) => r.unit.id).join()}',
                      ),
                      create: (c) => PropertyOwnersViewModel(
                        c.read<OwnershipsService>(),
                        units.organization,
                        [
                          for (final row in rows)
                            (id: row.unit.id, reference: row.unit.reference),
                        ],
                      )..load(),
                      child: PropertyOwnersTab(
                        propertyId: page.detail.id,
                        canWrite: canWrite,
                        canAddOwner: canWrite && !page.detail.isArchived,
                        units: [
                          for (final row in rows)
                            (id: row.unit.id, reference: row.unit.reference),
                        ],
                      ),
                    ),
                    _ => PropertyOverviewTab(
                      page: page,
                      rows: rows,
                      occupancy: occupancy,
                      canWrite: canWrite,
                      onRestore: viewModel.busy ? null : _restore,
                      onEdit: () => _edit(page.detail.id),
                    ),
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
