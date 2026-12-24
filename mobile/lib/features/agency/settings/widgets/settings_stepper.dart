import 'package:flutter/material.dart';

import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_style.dart';

/// Compteur « − 10 j + » (`.stp`) borné ; chaque bouton annonce sa cible.
class const SettingsStepper({
  super.key,
  required final int value,
  required final int min,
  required final int max,
  required final ValueChanged<int> onChanged,
  required final String label,
  final int step = 1,
  final String unit = 'j',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AgIconButton(
          icon: AgIcons.minus,
          label: 'Diminuer : $label',
          onPressed: value <= min
              ? null
              : () => onChanged((value - step).clamp(min, max)),
        ),
        Semantics(
          label: '$label : $value ${unit == 'j' ? 'jours' : unit}',
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 54),
            child: Text(
              '$value $unit',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontFeatures: [FontFeature.tabularFigures()],
                color: AgC.text,
              ),
            ),
          ),
        ),
        AgIconButton(
          icon: AgIcons.plus,
          label: 'Augmenter : $label',
          onPressed: value >= max
              ? null
              : () => onChanged((value + step).clamp(min, max)),
        ),
      ],
    );
  }
}

/// Ligne « intitulé, aide, compteur » des planches de délais.
class const SettingsStepperRow({
  super.key,
  required final String label,
  required final String description,
  required final SettingsStepper stepper,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: AgC.text,
                ),
              ),
              Text(description, style: AgText.caption),
            ],
          ),
        ),
        stepper,
      ],
    );
  }
}
