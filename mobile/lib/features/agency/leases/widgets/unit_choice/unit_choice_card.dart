import 'package:flutter/material.dart';

import '../../../kit/kit_style.dart';
import '../../models/unit_choice.dart';
import '../list/lease_thumb.dart';
import 'unit_choice_notice.dart';
import 'unit_choice_row.dart';

/// Carte d'un bien (.card.flat) : en-tête, puis ses logements ou la raison
/// pour laquelle aucun n'est disponible.
class const UnitChoiceCard({
  super.key,
  required final UnitChoiceProperty property,
  required final String? selectedId,
  required final ValueChanged<UnitChoiceUnit> onSelect,
  required final VoidCallback onOpenUnits,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: KitColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(property: property),
          const Divider(height: 1, thickness: 1, color: KitColors.line),
          ..._content(),
        ],
      ),
    );
  }

  List<Widget> _content() {
    if (property.hasNoUnit) {
      return [
        UnitChoiceNotice(
          alert: true,
          title: 'Ce bien n’a aucun logement enregistré',
          message:
              'Un bail porte toujours sur un logement précis (appartement, '
              'maison, chambre), jamais sur le bien dans son ensemble.',
          actionLabel: 'Gérer les logements de ce bien',
          onAction: onOpenUnits,
        ),
      ];
    }
    if (property.full) {
      final count = property.units.length;
      return [
        UnitChoiceNotice(
          title: count == 1
              ? 'Le seul logement de ce bien est déjà occupé'
              : 'Les $count logements de ce bien sont déjà occupés',
          message:
              'Aucun logement n’est disponible à la location aujourd’hui. '
              'Clôturez un bail en cours ou ajoutez un logement à ce bien.',
          actionLabel: 'Voir les logements de ce bien',
          onAction: onOpenUnits,
        ),
      ];
    }
    return [
      for (var i = 0; i < property.units.length; i++) ...[
        if (i > 0)
          const Divider(height: 1, thickness: 1, color: KitColors.line),
        UnitChoiceRow(
          unit: property.units[i],
          selected: property.units[i].id == selectedId,
          onTap: () => onSelect(property.units[i]),
        ),
      ],
    ];
  }
}

class const _Header({required final UnitChoiceProperty property})
    extends StatelessWidget {
  String get _badge => property.hasNoUnit
      ? 'Aucun logement'
      : property.full
      ? 'Complet'
      : '${property.freeCount} libre${property.freeCount > 1 ? 's' : ''}';

  Color get _color => property.hasNoUnit
      ? KitColors.error
      : property.full
      ? KitColors.night
      : KitColors.okDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        spacing: 10,
        children: [
          const LeaseThumb(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KitText.title.copyWith(fontSize: 13, height: 20 / 13),
                ),
                Text(
                  property.address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KitText.tiny.copyWith(color: KitColors.muted),
                ),
              ],
            ),
          ),
          Text(
            _badge,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: _color,
            ),
          ),
        ],
      ),
    );
  }
}
