import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';

class const AgLookupOption<T>({
  required final T value,
  required final String label,
  final String? sub,
}) {}

/// Feuille de choix avec recherche locale et affichage progressif. Renvoie
/// l'option touchée, ou null si la feuille est fermée sans choix.
Future<AgLookupOption<T>?> showAgLookupSheet<T>(
  BuildContext context, {
  required String title,
  required String searchHint,
  required List<AgLookupOption<T>> options,
  T? selected,
}) => showAgSheet<AgLookupOption<T>>(
  context,
  builder: (_) => _LookupSheet<T>(
    title: title,
    searchHint: searchHint,
    options: options,
    selected: selected,
  ),
);

class const _LookupSheet<T>({
  required final String title,
  required final String searchHint,
  required final List<AgLookupOption<T>> options,
  required final T? selected,
}) extends StatefulWidget {
  @override
  State<_LookupSheet<T>> createState() => _LookupSheetState<T>();
}

class _LookupSheetState<T>() extends State<_LookupSheet<T>> {
  static const _page = 30;

  String _query = '';
  int _shown = _page;

  List<AgLookupOption<T>> get _matches {
    final term = ListDisplaySpec.fold(_query.trim());
    if (term.isEmpty) return widget.options;
    return [
      for (final option in widget.options)
        if (ListDisplaySpec.fold('${option.label} ${option.sub ?? ''}')
            .contains(term))
          option,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    final visible = matches.take(_shown).toList();
    final height = MediaQuery.sizeOf(context).height * .78;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height),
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
              onChanged: (value) => setState(() {
                _query = value;
                _shown = _page;
              }),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 18,
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        'Aucun résultat',
                        textAlign: TextAlign.center,
                        style: AgText.of(14, 20, color: AgColors.muted),
                      ),
                    ),
                  ),
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0)
                    const SizedBox(
                      height: 1,
                      child: ColoredBox(color: AgColors.hairline),
                    ),
                  _LookupRow<T>(
                    option: visible[i],
                    selected: visible[i].value == widget.selected,
                  ),
                ],
                if (matches.length > _shown)
                  Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      onPressed: () => setState(() => _shown += _page),
                      child: Text('Afficher plus', style: AgText.linkSmall),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _LookupRow<T>({
  required final AgLookupOption<T> option,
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
  );
}
