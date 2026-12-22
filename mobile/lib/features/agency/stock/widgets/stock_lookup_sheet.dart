import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/services/api_exception.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';

class const StockLookupOption<T>({
  required final T? value,
  required final String label,
  final String? sub,
}) {}

typedef StockLookupSearch<T> = Future<List<StockLookupOption<T>>> Function(
  String query,
);

/// Feuille de choix alimentée par le serveur : recherche avec délai, panne
/// affichée à part de « Aucun résultat ». Une ligne facultative en tête
/// (« Aucune… ») renvoie une option sans valeur.
Future<StockLookupOption<T>?> showStockLookupSheet<T>(
  BuildContext context, {
  required String title,
  required String searchHint,
  required StockLookupSearch<T> search,
  T? selected,
  String? noneLabel,
}) => showAgSheet<StockLookupOption<T>>(
  context,
  builder: (_) => _LookupSheet<T>(
    title: title,
    searchHint: searchHint,
    search: search,
    selected: selected,
    noneLabel: noneLabel,
  ),
);

class const _LookupSheet<T>({
  required final String title,
  required final String searchHint,
  required final StockLookupSearch<T> search,
  required final T? selected,
  required final String? noneLabel,
}) extends StatefulWidget {
  @override
  State<_LookupSheet<T>> createState() => _LookupSheetState<T>();
}

class _LookupSheetState<T>() extends State<_LookupSheet<T>> {
  Timer? _debounce;
  int _ticket = 0;
  String _query = '';
  List<StockLookupOption<T>>? _results;
  String? _failure;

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

  @override
  Widget build(BuildContext context) {
    final results = _results;
    final none = widget.noneLabel;
    final showNone = none != null && _query.trim().isEmpty;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .78,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, right: 16),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(widget.title, style: AgText.sheetTitle),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Fermer',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 44,
                        minWidth: 44,
                      ),
                      child: Center(
                        child: Text('Fermer', style: AgText.linkSmall),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: AgSearchField(
              hint: widget.searchHint,
              semanticLabel: widget.searchHint,
              onChanged: _onQuery,
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                if (showNone)
                  _Row<T>(
                    option: StockLookupOption<T>(value: null, label: none),
                    selected: widget.selected == null,
                  ),
                if (_failure case final message?)
                  _Notice(
                    message: message,
                    actionLabel: 'Réessayer',
                    onAction: () => _run(_query),
                  )
                else if (results == null)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else if (results.isEmpty)
                  const _Notice(message: 'Aucun résultat')
                else
                  for (final option in results)
                    _Row<T>(
                      option: option,
                      selected: option.value == widget.selected,
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _Notice({
  required final String message,
  final String? actionLabel,
  final VoidCallback? onAction,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    child: Column(
      spacing: 4,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AgText.of(14, 20, color: AgColors.muted),
          ),
        ),
        if (actionLabel != null)
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            onPressed: onAction,
            child: Text(actionLabel!, style: AgText.linkSmall),
          ),
      ],
    ),
  );
}

class const _Row<T>({
  required final StockLookupOption<T> option,
  required final bool selected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: option.label,
    excludeSemantics: true,
    child: InkWell(
      onTap: () => Navigator.of(context).pop(option),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AgColors.hairline)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(option.label, style: AgText.body),
                      if (option.sub case final sub?)
                        Text(sub, style: AgText.small),
                    ],
                  ),
                ),
                Opacity(
                  opacity: selected ? 1 : 0,
                  child: const Icon(
                    AgIcons.check,
                    size: 20,
                    color: AgColors.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
