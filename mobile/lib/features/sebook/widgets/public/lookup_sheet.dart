import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../home/home_style.dart';
import 'public_controls.dart';
import 'public_style.dart';

class const LookupOption({
  required final String id,
  required final String title,
  final String? subtitle,
}) {}

/// Minuscules sans accents : la recherche d'une feuille ignore la casse et
/// les diacritiques.
String foldText(String text) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
  final lower = text.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    final at = from.indexOf(char);
    out.write(at < 0 ? char : to[at]);
  }
  return out.toString().trim();
}

/// Feuille de choix avec recherche (« lk » de la maquette) : huit lignes à la
/// fois, « Afficher plus », choix unique qui ferme la feuille. Renvoie
/// l'identifiant choisi, null si la feuille est fermée sans choix.
Future<String?> showLookupSheet(
  BuildContext context, {
  required String title,
  required List<LookupOption> options,
  required String? selectedId,
  String? searchHint,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x6614202A),
  elevation: 0,
  builder: (_) => _LookupSheet(
    title: title,
    options: options,
    selectedId: selectedId,
    searchHint: searchHint,
  ),
);

class const _LookupSheet({
  required final String title,
  required final List<LookupOption> options,
  required final String? selectedId,
  required final String? searchHint,
}) extends StatefulWidget {
  @override
  State<_LookupSheet> createState() => _LookupSheetState();
}

class _LookupSheetState() extends State<_LookupSheet> {
  static const _step = 8;

  final _search = TextEditingController();
  String _query = '';
  int _shown = _step;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<LookupOption> get _found {
    if (_query.isEmpty) return widget.options;
    return [
      for (final option in widget.options)
        if (foldText('${option.title} ${option.subtitle ?? ''}')
            .contains(_query))
          option,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final searching = widget.searchHint != null;
    final found = _found;
    final shown = searching ? found.take(_shown).toList() : found;
    final available =
        media.size.height - media.viewInsets.bottom - media.padding.top - 12;
    final limit = (media.size.height * .78).clamp(0.0, available);
    return Padding(
      padding: EdgeInsets.fromLTRB(10, 0, 10, 18 + media.viewInsets.bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: SizedBox(
          height: searching ? limit : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: limit),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: HomeColors.card,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2E14202A),
                    blurRadius: 28,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 18, bottom: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Semantics(
                                  header: true,
                                  child: Text(
                                    widget.title,
                                    style: TextStyle(
                                      fontSize: 17,
                                      height: 24 / 17,
                                      fontWeight: FontWeight.w600,
                                      color: HomeColors.text,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: PublicTextAction(
                                label: 'Fermer',
                                fontSize: 13,
                                onTap: () => Navigator.of(context).pop(),
                              ),
                            ),
                          ],
                        ),
                        if (searching)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: _SearchField(
                              controller: _search,
                              hint: widget.searchHint!,
                              onChanged: (value) => setState(() {
                                _query = foldText(value);
                                _shown = _step;
                              }),
                            ),
                          ),
                        Flexible(
                          child: ListView(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            children: [
                              for (final (index, option) in shown.indexed) ...[
                                if (index > 0)
                                  SizedBox(
                                    height: 1,
                                    child: ColoredBox(color: PublicColors.line),
                                  ),
                                _OptionRow(
                                  option: option,
                                  selected: option.id == widget.selectedId,
                                  onTap: () =>
                                      Navigator.of(context).pop(option.id),
                                ),
                              ],
                              if (found.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 18,
                                  ),
                                  child: Text(
                                    'Aucun résultat',
                                    textAlign: TextAlign.center,
                                    semanticsLabel: 'Aucun résultat',
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 20 / 14,
                                      color: HomeColors.muted,
                                    ),
                                  ),
                                ),
                              if (searching && found.length > _shown)
                                Center(
                                  child: PublicTextAction(
                                    label: 'Afficher plus',
                                    fontSize: 13,
                                    onTap: () =>
                                        setState(() => _shown += _step),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 7,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: SizedBox(
                        width: 36,
                        height: 5,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: EgBrightness.pick(
                              const Color(0xFFC4CFD1),
                              EgTokens.darkBorderToggle,
                            ),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(3),
                            ),
                          ),
                        ),
                      ),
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
}

class const _SearchField({
  required final TextEditingController controller,
  required final String hint,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: PublicLayout.controlHeight,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: HomeColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PublicColors.border),
      ),
      child: Row(
        spacing: 8,
        children: [
          ExcludeSemantics(
            child: Icon(PublicIcons.search, size: 18, color: HomeColors.muted),
          ),
          Expanded(
            child: Semantics(
              label: hint,
              textField: true,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  color: HomeColors.text,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  hintStyle: TextStyle(color: HomeColors.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _OptionRow({
  required final LookupOption option,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final subtitle = option.subtitle;
    return Semantics(
      button: true,
      selected: selected,
      label: option.title,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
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
                      Text(
                        option.title,
                        style: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: HomeColors.text,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PublicText.caption,
                        ),
                    ],
                  ),
                ),
                Icon(
                  PublicIcons.check,
                  size: 20,
                  color: selected ? HomeColors.accent : Colors.transparent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
