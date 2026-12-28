import 'dart:async';

import 'package:flutter/material.dart';

import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_overlays.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_style.dart';
import 'create_atoms.dart';

class const SheetChoice<T>({
  required final T value,
  required final String id,
  required final String title,
  final String? subtitle,
  final String? initials,
}) {}

typedef SheetLoader<T> = Future<List<SheetChoice<T>>> Function(String query);

/// Feuille de choix commune (logement, locataire, co-titulaire, lead) : recherche
/// côté serveur, huit lignes à la fois, états chargement, vide et erreur.
Future<T?> showCreateSelection<T>(
  BuildContext context, {
  required String title,
  required String searchHint,
  required SheetLoader<T> load,
  String? selectedId,
  Set<String> excluded = const {},
}) => showKitSheet<T>(
  context,
  maxHeightFactor: .78,
  builder: (_) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .78,
    child: _SelectionSheet<T>(
      title: title,
      searchHint: searchHint,
      load: load,
      selectedId: selectedId,
      excluded: excluded,
    ),
  ),
);

class const _SelectionSheet<T>({
  required final String title,
  required final String searchHint,
  required final SheetLoader<T> load,
  required final String? selectedId,
  required final Set<String> excluded,
}) extends StatefulWidget {
  @override
  State<_SelectionSheet<T>> createState() => _SelectionSheetState<T>();
}

class _SelectionSheetState<T>() extends State<_SelectionSheet<T>> {
  static const _page = 8;

  final TextEditingController _query = TextEditingController();
  Timer? _debounce;
  List<SheetChoice<T>> _rows = const [];
  bool _loading = true;
  bool _failed = false;
  int _shown = _page;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final ticket = ++_ticket;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final found = await widget.load(_query.text.trim());
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _rows = [
          for (final row in found)
            if (!widget.excluded.contains(row.id)) row,
        ];
        _shown = _page;
        _loading = false;
      });
    } on Exception {
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  void _typed(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _run);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _rows.take(_shown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: KitSheetTitle(widget.title)),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CreateLink(
                label: 'Fermer',
                onTap: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: KitInput(
            controller: _query,
            hint: widget.searchHint,
            onChanged: _typed,
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else if (_failed)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 16,
                  ),
                  child: Column(
                    spacing: 8,
                    children: [
                      Text(
                        'La recherche a échoué. Vérifiez votre connexion.',
                        textAlign: TextAlign.center,
                        style: KitText.error,
                      ),
                      KitTextButton(label: 'Réessayer', onPressed: _run),
                    ],
                  ),
                )
              else if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Aucun résultat',
                    textAlign: TextAlign.center,
                    style: KitText.sub,
                  ),
                )
              else ...[
                for (final row in visible) ...[
                  _Row(
                    row: row,
                    selected: row.id == widget.selectedId,
                    onTap: () => Navigator.pop(context, row.value),
                  ),
                  Divider(height: 1, color: KitColors.line),
                ],
                if (_rows.length > _shown)
                  Center(
                    child: CreateLink(
                      label: 'Afficher plus',
                      onTap: () => setState(() => _shown += _page),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class const _Row<T>({
  required final SheetChoice<T> row,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: row.subtitle == null ? row.title : '${row.title}, ${row.subtitle}',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            spacing: 12,
            children: [
              if (row.initials != null)
                KitAvatar(initials: row.initials!, size: 32),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.title,
                      style: KitText.body.copyWith(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    if (row.subtitle != null)
                      Text(
                        row.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.sub,
                      ),
                  ],
                ),
              ),
              if (selected)
                Icon(KitIcons.check, size: 20, color: KitColors.accent),
            ],
          ),
        ),
      ),
    ),
  );
}
