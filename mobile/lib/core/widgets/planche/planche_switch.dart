import 'package:flutter/material.dart';

import 'planche_style.dart';
import 'planche_tappable.dart';

/// Piste et pouce de l'interrupteur `.sw`, sans sémantique (réutilisée par
/// les lignes qui portent déjà la leur).
class const PlancheSwitchTrack({super.key, required final bool value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final motion = plancheMotion(context);
    return AnimatedContainer(
      duration: motion,
      width: 48,
      height: 28,
      decoration: BoxDecoration(
        color: value ? PlancheColors.accentFill : PlancheColors.toggleOff,
        borderRadius: BorderRadius.circular(14),
      ),
      child: AnimatedAlign(
        duration: motion,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: const Padding(
          padding: EdgeInsets.all(2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PlancheColors.onAccent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x4D14202A),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: SizedBox.square(dimension: 24),
          ),
        ),
      ),
    );
  }
}

/// Interrupteur `.sw` de 48×28 (zone tactile 48×44). `label` nomme le réglage
/// pour les lecteurs d'écran ; `onChanged` nul le désactive.
class const PlancheSwitch({
  super.key,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return Semantics(
      toggled: value,
      label: label,
      excludeSemantics: true,
      enabled: change != null,
      onTap: change == null ? null : () => change(!value),
      child: PlancheTappable(
        onTap: change == null ? null : () => change(!value),
        minWidth: 48,
        focusRadius: 16,
        builder: (context, pressed) => Opacity(
          opacity: change == null ? .45 : 1,
          child: PlancheSwitchTrack(value: value),
        ),
      ),
    );
  }
}
