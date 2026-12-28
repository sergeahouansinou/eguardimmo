import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/drafts.dart';
import '../models/rights.dart';
import '../viewmodels/unit_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import '../widgets/rights_notice.dart';
import '../widgets/unit_annexes_tab.dart';
import '../widgets/unit_overview_tab.dart';
import '../widgets/unit_ownerships_tab.dart';
import '../widgets/unit_photos_tab.dart';

class const UnitScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  static const tabs = ['Aperçu', 'Photos', 'Propriétaires', 'Annexes'];

  @override
  State<UnitScreen> createState() => _UnitScreenState();
}

class _UnitScreenState() extends State<UnitScreen> {
  late int _tab = widget.initialTab.clamp(0, UnitScreen.tabs.length - 1);
  String? _error;

  Future<void> _reloadAll() async {
    await Future.wait([
      context.read<UnitViewModel>().load(),
      context.read<AnnexesViewModel>().load(),
    ]);
  }

  Future<void> _edit(UnitPage page) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitForm,
      arguments: UnitFormArgs(unitId: page.unit.id),
    );
    if (mounted) unawaited(_reloadAll());
  }

  Future<void> _addAnnex(UnitPage page) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitForm,
      arguments: UnitFormArgs(
        propertyId: page.unit.propertyId,
        propertyName: page.unit.propertyName,
        parentUnitId: page.unit.id,
        parentLabel: page.unit.reference,
      ),
    );
    if (mounted) unawaited(_reloadAll());
  }

  Future<void> _archive(UnitPage page) async {
    final viewModel = context.read<UnitViewModel>();
    final archive = !page.unit.isArchived;
    final occupied = page.occupancy?.vacant == false;
    if (archive) {
      final confirmed = await confirmAction(
        context,
        title: 'Archiver ce lot ?',
        message: occupied
            ? 'Ce lot est actuellement loué : l’archivage n’arrête pas le bail en cours. Le lot reste consultable et peut être restauré.'
            : 'Le lot reste consultable et peut être restauré.',
        confirmLabel: 'Archiver',
        keepLabel: 'Conserver',
        destructive: false,
      );
      if (!confirmed) return;
    }
    final outcome = archive
        ? await viewModel.archive()
        : await viewModel.restore();
    if (!mounted) return;
    setState(() => _error = outcome is WriteRejected ? outcome.message : null);
    if (outcome is WriteSaved) {
      unawaited(context.read<AnnexesViewModel>().load());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(archive ? 'Lot archivé.' : 'Lot restauré.')),
      );
    }
  }

  Widget? _footer(UnitPage? page, bool canWrite, bool busy) {
    if (page == null || !canWrite) return null;
    if (_tab != 0) return null;
    return AppButton(
      label: page.unit.isArchived ? 'Restaurer ce lot' : 'Archiver ce lot',
      style: AppButtonStyle.outline,
      expanded: true,
      loading: busy,
      onPressed: () => _archive(page),
    );
  }

  Widget? _actions(UnitPage? page, bool canWrite) {
    if (page == null || !canWrite) return null;
    final (String, VoidCallback)? add = switch (_tab) {
      2 => ('Ajouter un propriétaire', () => addOwnership(context)),
      3 when !page.unit.isArchived && !page.unit.isAnnex => (
        'Ajouter une annexe',
        () => _addAnnex(page),
      ),
      _ => null,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (add case (final label, final onPressed))
          AppIconButton(
            icon: Icons.add_rounded,
            tooltip: label,
            onPressed: onPressed,
          ),
        AppIconButton(
          icon: Icons.edit_outlined,
          tooltip: 'Modifier',
          onPressed: () => _edit(page),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UnitViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final canWrite = access.state.dataOrNull?.canEditProperties ?? false;
    final page = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: page?.unit.reference ?? 'Lot',
      fallbackRoute: RouteName.agencyPropertiesHome,
      action: _actions(page, canWrite),
      bottom: page == null
          ? null
          : UnderlineTabs(
              labels: UnitScreen.tabs,
              selectedIndex: _tab,
              onChanged: (index) => setState(() => _tab = index),
            ),
      footer: _footer(page, canWrite, viewModel.busy),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RightsNotice(access),
          Expanded(
            child: AsyncBody<UnitPage>(
              state: viewModel.state,
              onRetry: viewModel.load,
              builder: (context, page) => switch (_tab) {
                1 => UnitPhotosTab(
                  reference: page.unit.reference,
                  canWrite: canWrite,
                ),
                2 => UnitOwnershipsTab(canWrite: canWrite),
                3 => const UnitAnnexesTab(),
                _ => UnitOverviewTab(
                  page: page,
                  error: _error,
                  onRefresh: () async {
                    await Future.wait([viewModel.load(), access.load()]);
                  },
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}
