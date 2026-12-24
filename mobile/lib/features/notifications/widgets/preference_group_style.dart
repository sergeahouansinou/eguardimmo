import 'package:flutter/widgets.dart';

import '../../../core/widgets/planche/planche.dart';

/// Glyphe et teinte d'un groupe de notifications ; un groupe inconnu prend
/// la cloche.
abstract final class PreferenceGroupStyle() {
  static IconData icon(String group) => PlancheIcons.of(switch (group) {
    'Finances' || 'Loyers' || 'Reversements' || 'Fonds des mandants' => 0xf8ee,
    'Conformité' || 'Assurance' => 0xf7d0,
    'Baux' || 'Congé' || 'Mandats' => 0xf639,
    'Interventions' => 0xf8a1,
    'Messagerie' => 0xf8bd,
    'Agenda' || 'Rappels' => 0xf5b0,
    'Support' => 0xf5a6,
    'Données personnelles' => 0xf4c9,
    _ => 0xf3e1,
  });

  static PlancheTone tone(String group) => switch (group) {
    'Conformité' || 'Assurance' || 'Support' => PlancheTone.warning,
    'Interventions' => PlancheTone.neutral,
    'Données personnelles' => PlancheTone.danger,
    _ => PlancheTone.info,
  };
}
