import 'package:flutter/material.dart';

import '../../kit/kit_buttons.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate.dart';
import '../models/mandate_overview.dart';
import 'mandate_icons.dart';

typedef UnitAction = ({String label, VoidCallback? onTap});

/// Logements couverts (.lst > .ur) et lien « Ajouter un logement ».
List<Widget> unitsChildren(
  Mandate mandate, {
  required MandateOverview? overview,
  required UnitAction? Function(MandateUnitLine line) actionFor,
  required VoidCallback? onAdd,
}) {
  final cells = <Widget>[];
  MandateUnitLine? previous;
  var previousHadAction = false;
  for (final line in mandate.units) {
    final action = actionFor(line);
    final letting = line.unitId == null
        ? null
        : overview?.lettingOf(line.unitId!);
    cells.add(
      _UnitRow(
        line: line,
        rent: letting?.rent?.text,
        separated: previous != null && !previousHadAction,
      ),
    );
    if (action != null) cells.add(_UnitAction(action: action));
    previous = line;
    previousHadAction = action != null;
  }
  return [
    if (cells.isNotEmpty)
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: KitColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: KitColors.border),
        ),
        child: Column(children: cells),
      )
    else
      const Text('Aucun logement couvert par ce mandat.', style: KitText.sub),
    if (onAdd != null)
      Align(
        alignment: Alignment.centerLeft,
        child: KitTextButton(
          label: 'Ajouter un logement',
          icon: KitIcons.plus,
          onPressed: onAdd,
        ),
      ),
  ];
}

class const _UnitRow({
  required final MandateUnitLine line,
  required final String? rent,
  required final bool separated,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ended = line.endDate;
    final title = line.propertyName ?? 'Logement indisponible';
    final subtitle = ended != null
        ? 'Sorti du mandat le ${MandateText.day(ended)}'
        : '${line.reference ?? '—'} · depuis le ${MandateText.day(line.validFrom)}';
    return Semantics(
      container: true,
      label: [title, subtitle, ?rent, if (ended != null) 'Sorti'].join(', '),
      excludeSemantics: true,
      child: Opacity(
        opacity: ended != null ? .45 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: separated
                ? const Border(top: BorderSide(color: KitColors.line))
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              spacing: 10,
              children: [
                const Icon(
                  MandateIcons.home,
                  size: 20,
                  color: KitColors.accentDark,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.title.copyWith(fontSize: 13),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.tiny,
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (rent != null)
                        Text(
                          rent!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KitText.title.copyWith(fontSize: 13),
                        ),
                      if (ended != null)
                        const Text(
                          'Sorti',
                          style: TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w600,
                            color: KitColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _UnitAction({required final UnitAction action})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
    child: Opacity(
      opacity: action.onTap == null ? .45 : 1,
      child: SizedBox(
        width: double.infinity,
        child: KitTextButton(label: action.label, onPressed: action.onTap),
      ),
    ),
  );
}
