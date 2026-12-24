import 'package:flutter/material.dart';

import '../../properties/models/country_catalog.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';

Future<String?> showPlaceCountrySheet(
  BuildContext context, {
  required String selected,
}) => showAgSheet<String>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Semantics(
          header: true,
          child: Text('Choisir un pays', style: AgText.sheetTitle),
        ),
      ),
      Flexible(
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            for (final entry in CountryCatalog.entries)
              _CountryRow(
                entry: entry,
                selected: entry.code == selected,
                onTap: () => Navigator.of(sheet).pop(entry.code),
              ),
          ],
        ),
      ),
    ],
  ),
);

class const _CountryRow({
  required final CountryEntry entry,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${entry.name} (${entry.code})',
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
              Expanded(child: Text(entry.name, style: AgText.body)),
              Text(entry.code, style: AgText.tiny),
              Opacity(
                opacity: selected ? 1 : 0,
                child: const Icon(
                  AgIcons.check,
                  size: 18,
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
