import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../models/certificate_subject.dart';
import '../models/subject_option.dart';
import '../services/subject_lookup_service.dart';
import '../viewmodels/subject_search_viewmodel.dart';

/// Choix d'un objet par recherche. La feuille se pose au-dessus du
/// navigateur racine, hors des providers de l'écran : le service et
/// l'organisation lui sont donc passés.
Future<SubjectOption?> showSubjectSheet(
  BuildContext context, {
  required String title,
  required SubjectLookupService service,
  required String organization,
  required List<SubjectKind> kinds,
}) => showAppSheet<SubjectOption>(
  context,
  builder: (_) => SubjectPickerSheet(
    title: title,
    service: service,
    organization: organization,
    kinds: kinds,
  ),
);

class const SubjectPickerSheet({
  super.key,
  required final String title,
  required final SubjectLookupService service,
  required final String organization,
  required final List<SubjectKind> kinds,
}) extends StatefulWidget {
  static const searchDelay = Duration(milliseconds: 350);

  @override
  State<SubjectPickerSheet> createState() => _SubjectPickerSheetState();
}

class _SubjectPickerSheetState() extends State<SubjectPickerSheet> {
  late SubjectKind _kind = widget.kinds.first;
  late SubjectSearchViewModel _search = _newSearch();
  final _query = TextEditingController();
  Timer? _debounce;

  SubjectSearchViewModel _newSearch() =>
      SubjectSearchViewModel(widget.service, widget.organization, _kind);

  @override
  void initState() {
    super.initState();
    _startSearch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _search.dispose();
    super.dispose();
  }

  void _startSearch() {
    if (_kind != SubjectKind.organization) {
      unawaited(_search.search(_query.text));
    }
  }

  void _selectKind(SubjectKind kind) {
    if (kind == _kind) return;
    _debounce?.cancel();
    final previous = _search;
    setState(() {
      _kind = kind;
      _query.clear();
      _search = _newSearch();
    });
    previous.dispose();
    _startSearch();
  }

  void _onQuery(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      SubjectPickerSheet.searchDelay,
      () => unawaited(_search.search(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(widget.title, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        if (widget.kinds.length > 1)
          ChoiceWrap(
            children: [
              for (final kind in widget.kinds)
                AppChoiceChip(
                  label: kind.label,
                  selected: kind == _kind,
                  onSelected: () => _selectKind(kind),
                ),
            ],
          ),
        if (_kind == SubjectKind.organization)
          _OptionTile(
            option: SubjectOption.organization(widget.organization),
            onTap: () =>
                Navigator.of(context)
                    .pop(SubjectOption.organization(widget.organization)),
          )
        else ...[
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _query,
            onChanged: _onQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Rechercher un ${_kind.label.toLowerCase()}',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: AppSpacing.icon,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ListenableBuilder(
            listenable: _search,
            builder: (context, _) => _Results(
              state: _search.state,
              onRetry: () => _search.search(_query.text),
            ),
          ),
        ],
      ],
    );
  }
}

class const _Results({
  required final LoadState<SubjectSearch> state,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = state.dataOrNull;
    if (data == null) {
      return switch (state) {
        Failed<SubjectSearch>(:final message) => SizedBox(
          height: 200,
          child: StateMessage(
            message: message,
            actionLabel: 'Réessayer',
            onAction: onRetry,
          ),
        ),
        _ => const SizedBox(
          height: 200,
          child: Skeleton(kind: SkeletonKind.compact, bare: true),
        ),
      };
    }
    if (data.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(
          'Aucun résultat pour cette recherche.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in data.items)
          _OptionTile(
            option: option,
            onTap: () => Navigator.of(context).pop(option),
          ),
        if (data.hasMore)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              'Liste partielle : précisez votre recherche pour voir les autres résultats.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}

class const _OptionTile({
  required final SubjectOption option,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.control),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(option.title, style: Theme.of(context).textTheme.bodyLarge),
            if (option.detailOrNull case final detail?)
              Text(
                detail,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.palette.textMuted),
              ),
          ],
        ),
      ),
    ),
  );
}
