import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/form_references.dart';
import '../services/maintenance_catalog_service.dart';
import '../viewmodels/unit_search_viewmodel.dart';

Future<UnitOption?> showUnitPicker(
  BuildContext context, {
  required String organization,
}) {
  final catalog = context.read<MaintenanceCatalogService>();
  return showAppSheet<UnitOption>(
    context,
    pinnedHeader: true,
    builder: (_) => ChangeNotifierProvider(
      create: (_) => UnitSearchViewModel(catalog, organization)..search(''),
      child: const _UnitPickerSheet(),
    ),
  );
}

class const _UnitPickerSheet() extends StatefulWidget {
  @override
  State<_UnitPickerSheet> createState() => _UnitPickerSheetState();
}

class _UnitPickerSheetState() extends State<_UnitPickerSheet> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<UnitSearchViewModel>();
    final theme = Theme.of(context);
    final p = context.palette;
    final height = MediaQuery.sizeOf(context).height * .5;
    return PinnedSheetBody(
      header: [
        Semantics(
          header: true,
          child: Text('Choisir un lot', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Rechercher', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onFieldSubmitted: model.search,
          decoration: InputDecoration(
            hintText: 'Ex. : Résidence Les Cocotiers, A12',
            suffixIcon: IconButton(
              tooltip: 'Lancer la recherche',
              icon: const Icon(Icons.search_rounded),
              onPressed: () => model.search(_search.text),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (model.searchTooShort)
          const InlineMessage(
            message: 'Saisissez au moins 2 caractères pour filtrer.',
            tone: PillTone.info,
          ),
      ],
      body: SizedBox(
        height: height,
        child: _Results(model: model, color: p.textMuted),
      ),
    );
  }
}

class const _Results({
  required final UnitSearchViewModel model,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (model.items.isEmpty) {
      if (model.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (model.failure case final message?) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Réessayer',
                style: AppButtonStyle.outline,
                onPressed: model.retry,
              ),
            ],
          ),
        );
      }
      return Center(
        child: Text(
          'Aucun lot ne correspond à cette recherche.',
          style: TextStyle(color: color),
          textAlign: TextAlign.center,
        ),
      );
    }
    return ListView(
      children: [
        for (final unit in model.items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(unit.title),
            subtitle: unit.typeLabel == null ? null : Text(unit.typeLabel!),
            onTap: () => Navigator.of(context).pop(unit),
          ),
        if (model.failure case final message?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: InlineMessage(message: message),
          ),
        if (model.hasMore)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: AppButton(
              label: 'Voir plus de lots',
              style: AppButtonStyle.outline,
              expanded: true,
              loading: model.loading,
              onPressed: model.loadMore,
            ),
          ),
      ],
    );
  }
}
