import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'ag_style.dart';

/// Pied d'action flottant en verre : capsule à 16 px des bords, posée au-dessus
/// de la barre système.
class const AgDock({super.key, required final List<Widget> children})
    extends StatelessWidget {
  static const reserve = 92.0;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, math.max(inset - 10, 12)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  EgBrightness.pick(
                    const Color(0xB8FFFFFF),
                    const Color(0xB81F1F1F),
                  ),
                  EgBrightness.pick(
                    const Color(0x80FFFFFF),
                    const Color(0x801F1F1F),
                  ),
                ],
              ),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: EgBrightness.pick(
                  const Color(0x1F14202A),
                  const Color(0x1FFFFFFF),
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(spacing: 2, children: children),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton principal du pied : plein, 40 px, remplit l'espace restant.
class const AgDockButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
  final bool busy = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final fill = danger ? AgColors.card : AgColors.accentFill;
    final ink = danger ? AgColors.error : AgColors.onAccent;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: enabled
              ? fill
              : EgBrightness.pick(
                  const Color(0xFFE3EAEC),
                  EgTokens.darkBgDisabled,
                ),
          shape: StadiumBorder(
            side: danger
                ? BorderSide(
                    color: EgBrightness.pick(
                      const Color(0xFFE4B8B3),
                      EgTokens.darkDangerBorder,
                    ),
                  )
                : BorderSide.none,
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    if (busy)
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: ink,
                        ),
                      )
                    else if (icon != null)
                      Icon(
                        icon,
                        size: 18,
                        color: enabled ? ink : AgColors.disabled,
                      ),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.of(
                          14,
                          20,
                          weight: FontWeight.w600,
                          color: enabled ? ink : AgColors.disabled,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Action secondaire du pied : icône au-dessus d'un libellé de 11 px.
class const AgDockSide({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = danger ? AgColors.error : AgColors.accentDark;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: 64,
            maxWidth: 86,
            minHeight: 46,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 1,
              children: [
                if (icon != null) Icon(icon, size: 18, color: color),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: AgText.of(
                    11,
                    13,
                    weight: FontWeight.w600,
                    color: color,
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

/// Zone de gauche du pied : un chiffre en gras puis sa légende.
class const AgDockCount({
  super.key,
  required final String value,
  required final String caption,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 14, right: 2),
    child: SizedBox(
      width: 74,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: AgText.of(15, 18, weight: FontWeight.w600)),
          Text(caption, style: AgText.of(11, 13, color: AgColors.muted)),
        ],
      ),
    ),
  );
}
