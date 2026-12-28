import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import '../forms/select_field.dart';

typedef RemoteSearch<T> = Future<List<SelectOption<T>>> Function(String query);

/// Feuille de choix alimentée par le serveur : recherche avec délai, état de
/// chargement, panne affichée (jamais confondue avec « aucun résultat »).
Future<SelectOption<T>?> showRemotePicker<T>(
  BuildContext context, {
  required String title,
  required RemoteSearch<T> search,
  T? selected,
  String? createLabel,
  Future<SelectOption<T>?> Function(BuildContext context)? onCreate,
}) => showAppSheet<SelectOption<T>>(
  context,
  pinnedHeader: true,
  builder: (_) => _RemotePickerSheet<T>(
    title: title,
    search: search,
    selected: selected,
    createLabel: createLabel,
    onCreate: onCreate,
  ),
);

class const _RemotePickerSheet<T>({
  required final String title,
  required final RemoteSearch<T> search,
  required final T? selected,
  required final String? createLabel,
  required final Future<SelectOption<T>?> Function(BuildContext context)?
  onCreate,
}) extends StatefulWidget {
  @override
  State<_RemotePickerSheet<T>> createState() => _RemotePickerSheetState<T>();
}

class _RemotePickerSheetState<T>() extends State<_RemotePickerSheet<T>> {
  Timer? _debounce;
  int _ticket = 0;
  List<SelectOption<T>>? _results;
  String? _failure;
  String _query = '';

  @override
  void initState() {
    super.initState();
    unawaited(_run(''));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onQuery(String value) {
    _query = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _run(value));
  }

  Future<void> _run(String query) async {
    final ticket = ++_ticket;
    setState(() {
      _results = null;
      _failure = null;
    });
    try {
      final found = await widget.search(query);
      if (mounted && ticket == _ticket) setState(() => _results = found);
    } on ApiException catch (error) {
      if (mounted && ticket == _ticket) {
        setState(() => _failure = error.message);
      }
    } on Exception {
      if (mounted && ticket == _ticket) {
        setState(() => _failure = 'Recherche impossible. Réessayez.');
      }
    }
  }

  Future<void> _create() async {
    final created = await widget.onCreate!(context);
    if (created != null && mounted) Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final results = _results;
    return PinnedSheetBody(
      header: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(widget.title, style: theme.textTheme.titleLarge),
              ),
            ),
            if (widget.onCreate != null)
              IconButton(
                tooltip: widget.createLabel ?? 'Nouveau',
                icon: Icon(Icons.add_rounded, color: p.link),
                onPressed: _create,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          onChanged: _onQuery,
          decoration: const InputDecoration(
            hintText: 'Rechercher',
            prefixIcon: Icon(Icons.search_rounded, size: AppSpacing.icon),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      children: [
        if (_failure case final message?)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Text(message, textAlign: TextAlign.center),
                TextButton(
                  onPressed: () => _run(_query),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          )
        else if (results == null)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (results.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Aucun résultat.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
            ),
          )
        else
          for (final option in results)
            InkWell(
              onTap: () => Navigator.of(context).pop(option),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.control,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(option.label, style: theme.textTheme.bodyLarge),
                          if (option.hint case final hint?)
                            Text(
                              hint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: p.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (option.value == widget.selected)
                      Icon(Icons.check_rounded, color: p.primary),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

/// Champ dont la valeur se choisit dans une liste du serveur.
class const RemotePickerField<T>({
  super.key,
  required final String label,
  required final String? valueLabel,
  required final RemoteSearch<T> search,
  required final ValueChanged<SelectOption<T>?> onChanged,
  final T? value,
  final String placeholder = 'Choisir',
  final String? errorText,
  final bool clearable = false,
  final String? createLabel,
  final Future<SelectOption<T>?> Function(BuildContext context)? onCreate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    Future<void> open() async {
      final picked = await showRemotePicker<T>(
        context,
        title: label,
        search: search,
        selected: value,
        createLabel: createLabel,
        onCreate: onCreate,
      );
      if (picked != null) onChanged(picked);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: true,
          label: '$label : ${valueLabel ?? placeholder}',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: AppRadius.field,
            onTap: open,
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                suffixIcon: clearable && valueLabel != null
                    ? IconButton(
                        tooltip: 'Effacer',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => onChanged(null),
                      )
                    : const Icon(Icons.search_rounded),
              ),
              child: Text(
                valueLabel ?? placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: valueLabel == null ? p.textSubtle : p.text,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
