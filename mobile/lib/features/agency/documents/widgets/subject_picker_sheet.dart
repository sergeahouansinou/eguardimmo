import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';
import '../models/document_kinds.dart';
import '../models/subject_option.dart';
import '../services/subject_search_service.dart';
import '../viewmodels/subject_search_viewmodel.dart';

/// Sélecteur à recherche d'un lot, d'un bail, d'un locataire ou d'un mandat.
/// Le service est passé explicitement : la feuille se pose au-dessus de la
/// route, hors de ses providers.
Future<SubjectOption?> showSubjectPicker(
  BuildContext context, {
  required SubjectSearchService service,
  required String organization,
  required List<SubjectType> types,
}) => showAppSheet<SubjectOption>(
  context,
  builder: (_) => SubjectPickerSheet(
    service: service,
    organization: organization,
    types: types,
  ),
);

class const SubjectPickerSheet({
  super.key,
  required final SubjectSearchService service,
  required final String organization,
  required final List<SubjectType> types,
}) extends StatefulWidget {
  @override
  State<SubjectPickerSheet> createState() => _SubjectPickerSheetState();
}

class _SubjectPickerSheetState() extends State<SubjectPickerSheet> {
  late final SubjectSearchViewModel _viewModel = SubjectSearchViewModel(
    widget.service,
    widget.organization,
    widget.types.first,
  )..load();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Choisir un rattachement',
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (widget.types.length > 1) ...[
            ChoiceWrap(
              children: [
                for (final type in widget.types)
                  AppChoiceChip(
                    label: type.label,
                    selected: type == _viewModel.type,
                    onSelected: () => _viewModel.setType(type),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          SizedBox(
            height: AppSpacing.control,
            child: TextField(
              onChanged: _viewModel.setQuery,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Nom, référence, adresse…',
                prefixIcon: Icon(Icons.search_rounded, size: AppSpacing.icon),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 300,
            child: AsyncBody<SubjectResults>(
              state: _viewModel.state,
              onRetry: _viewModel.load,
              skeleton: SkeletonKind.list,
              isEmpty: (results) => results.options.isEmpty,
              emptyMessage: 'Aucun résultat pour cette recherche.',
              builder: (context, results) => ListView(
                children: [
                  for (var i = 0; i < results.options.length; i++)
                    RuledItem(
                      position: RuledPosition.of(i, results.options.length),
                      child: CompactRow(
                        title: results.options[i].label,
                        subtitle: results.options[i].detail,
                        onTap: () =>
                            Navigator.of(context).pop(results.options[i]),
                      ),
                    ),
                  if (results.hasMore)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(
                        'Seuls les ${SubjectSearchService.pageSize} premiers résultats s’affichent : précisez la recherche.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.palette.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
