import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../shared/lookup_service.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/drafts.dart';
import '../models/rights.dart';
import '../services/catalog_service.dart';
import '../viewmodels/property_viewmodel.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import '../widgets/contact_sheets.dart';
import '../widgets/property_contacts_tab.dart';
import '../widgets/property_overview_tab.dart';
import '../widgets/property_photos_tab.dart';
import '../widgets/property_units_tab.dart';
import '../widgets/rights_notice.dart';

class const PropertyScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  static const tabs = ['Aperçu', 'Lots', 'Contacts', 'Photos'];

  @override
  State<PropertyScreen> createState() => _PropertyScreenState();
}

class _PropertyScreenState() extends State<PropertyScreen> {
  late int _tab = widget.initialTab.clamp(0, PropertyScreen.tabs.length - 1);
  String? _error;

  Future<void> _edit(PropertyPage page) async {
    final viewModel = context.read<PropertyViewModel>();
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPropertyForm,
      arguments: PropertyFormArgs(propertyId: page.detail.id),
    );
    if (saved != null && mounted) unawaited(viewModel.load());
  }

  Future<void> _archive(PropertyPage page) async {
    final viewModel = context.read<PropertyViewModel>();
    final archive = !page.detail.isArchived;
    if (archive) {
      final confirmed = await confirmAction(
        context,
        title: 'Archiver ce bien ?',
        message: 'Le bien reste consultable et peut être restauré. Ses lots doivent déjà être archivés.',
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(archive ? 'Bien archivé.' : 'Bien restauré.')),
      );
    }
  }

  Future<void> _addUnit(PropertyPage page) async {
    final units = context.read<UnitListViewModel>();
    final viewModel = context.read<PropertyViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitForm,
      arguments: UnitFormArgs(
        propertyId: page.detail.id,
        propertyName: page.detail.name,
      ),
    );
    if (!mounted) return;
    unawaited(units.load());
    unawaited(viewModel.load());
  }

  Future<void> _addContact(PropertyPage page) {
    final contacts = context.read<PropertyContactsViewModel>();
    return showAddContactSheet(
      context,
      contacts: contacts,
      lookup: context.read<LookupService>(),
      catalog: context.read<CatalogService>(),
      organization: contacts.organization,
      propertyId: page.detail.id,
    );
  }

  Widget? _footer(PropertyPage? page, bool canWrite, bool busy) {
    if (page == null || !canWrite) return null;
    return switch (_tab) {
      0 => AppButton(
        label: page.detail.isArchived
            ? 'Restaurer ce bien'
            : 'Archiver ce bien',
        style: AppButtonStyle.outline,
        expanded: true,
        loading: busy,
        onPressed: () => _archive(page),
      ),
      1 when !page.detail.isArchived => AppButton(
        label: 'Ajouter un lot',
        expanded: true,
        onPressed: () => _addUnit(page),
      ),
      2 => AppButton(
        label: 'Ajouter un contact',
        expanded: true,
        onPressed: () => _addContact(page),
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PropertyViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final canWrite = access.state.dataOrNull?.canEditProperties ?? false;
    final page = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: page?.detail.name ?? 'Bien',
      fallbackRoute: RouteName.agencyPropertiesHome,
      action: page != null && canWrite
          ? TextButton(
              onPressed: () => _edit(page),
              child: const Text('Modifier'),
            )
          : null,
      bottom: page == null
          ? null
          : UnderlineTabs(
              labels: PropertyScreen.tabs,
              selectedIndex: _tab,
              onChanged: (index) => setState(() => _tab = index),
            ),
      footer: _footer(page, canWrite, viewModel.busy),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RightsNotice(access),
          Expanded(
            child: AsyncBody<PropertyPage>(
              state: viewModel.state,
              onRetry: viewModel.load,
              builder: (context, page) => switch (_tab) {
                1 => const PropertyUnitsTab(),
                2 => PropertyContactsTab(canWrite: canWrite),
                3 => const PropertyPhotosTab(),
                _ => PropertyOverviewTab(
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
