import 'package:flutter/material.dart';

import '../../ui/ag_glyph.dart';
import '../../ui/ag_style.dart';
import '../models/unit_characteristics.dart';
import 'lot_controls.dart';

/// Caractéristique booléenne d'un lot : clé serveur, libellés des deux modes
/// (création : court ; modification : intitulé complet) et pictogramme.
class const LotFlag({
  required final String key,
  required final String label,
  required final String editLabel,
  final IconData? icon,
  final AgGlyphs? glyph,
}) {}

abstract final class LotFlags() {
  static const _font = 'AuthIcons';

  static const _residential = [
    LotFlag(
      key: 'has_elevator',
      label: 'Ascenseur',
      editLabel: 'Ascenseur',
      glyph: AgGlyphs.documentTransfer,
    ),
    LotFlag(
      key: 'has_balcony',
      label: 'Balcon',
      editLabel: 'Balcon',
      glyph: AgGlyphs.garage,
    ),
  ];

  static const _parking = [
    LotFlag(
      key: 'covered',
      label: 'Couvert',
      editLabel: 'Couvert',
      icon: IconData(0xf447, fontFamily: _font),
    ),
    LotFlag(
      key: 'has_charging_point',
      label: 'Borne de recharge',
      editLabel: 'Borne de recharge',
      icon: IconData(0xf593, fontFamily: _font),
    ),
  ];

  static const _commercial = [
    LotFlag(
      key: 'has_storefront',
      label: 'Vitrine sur rue',
      editLabel: 'Vitrine',
      icon: IconData(0xf57e, fontFamily: _font),
    ),
    LotFlag(
      key: 'accessible_reduced_mobility',
      label: 'Accessible PMR',
      editLabel: 'Accessible aux personnes à mobilité réduite',
    ),
  ];

  static const _storage = [
    LotFlag(
      key: 'lockable',
      label: 'Verrouillable',
      editLabel: 'Verrouillable',
      icon: IconData(0xf4c8, fontFamily: _font),
    ),
  ];

  static const _land = [
    LotFlag(
      key: 'fenced',
      label: 'Clôturé',
      editLabel: 'Clôturé',
      icon: IconData(0xf7cf, fontFamily: _font),
    ),
    LotFlag(
      key: 'buildable',
      label: 'Constructible',
      editLabel: 'Constructible',
    ),
  ];

  static List<LotFlag> of(UnitSense? sense) => switch (sense) {
    UnitSense.residential => _residential,
    UnitSense.parking => _parking,
    UnitSense.commercial => _commercial,
    UnitSense.storage => _storage,
    UnitSense.land => _land,
    null => const [],
  };

  static String title(UnitSense? sense) => switch (sense) {
    UnitSense.residential || null => 'Pièces et équipements',
    UnitSense.parking => 'Caractéristiques du parking',
    UnitSense.storage => 'Caractéristiques de la cave',
    UnitSense.commercial => 'Caractéristiques du local',
    UnitSense.land => 'Caractéristiques du terrain',
  };
}

/// Ligne d'option de la création : pictogramme, libellé, interrupteur.
class const LotOptionRow({
  super.key,
  required final String label,
  required final bool value,
  required final ValueChanged<bool> onChanged,
  final IconData? icon,
  final AgGlyphs? glyph,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 44),
    child: Row(
      spacing: 10,
      children: [
        SizedBox.square(
          dimension: 18,
          child: switch ((glyph, icon)) {
            (final AgGlyphs shape, _) => AgGlyph(
              shape,
              size: 18,
              color: AgColors.muted,
            ),
            (_, final IconData data) => Icon(
              data,
              size: 18,
              color: AgColors.muted,
            ),
            _ => null,
          },
        ),
        Expanded(
          child: Text(label, style: AgText.of(14, 20, weight: FontWeight.w500)),
        ),
        LotSwitch(value: value, label: label, onChanged: onChanged),
      ],
    ),
  );
}
