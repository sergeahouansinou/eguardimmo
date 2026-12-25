import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'kit_buttons.dart';
import 'kit_style.dart';

/// Action secondaire du pied : icône au-dessus d'un libellé de 11 px.
class const KitDockAction({
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
});

/// Pied d'écran de la maquette (.dock). Une seule action : bouton seul, sans
/// capsule. Plusieurs : capsule de verre, note ou compteur à gauche, actions
/// secondaires de part et d'autre du bouton principal.
class const KitDock({
  super.key,
  final String? primaryLabel,
  final VoidCallback? onPrimary,
  final bool primaryBusy = false,
  final IconData? primaryIcon,
  final KitDockAction? left,
  final KitDockAction? right,
  final Widget? note,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hasPrimary = primaryLabel != null;
    final solo = hasPrimary && left == null && right == null && note == null;
    if (solo) {
      return SizedBox(
        height: 50,
        child: _Solo(
          label: primaryLabel!,
          onPressed: onPrimary,
          busy: primaryBusy,
          icon: primaryIcon,
        ),
      );
    }
    final onlyAction =
        !hasPrimary && note == null && (left == null) != (right == null);
    if (onlyAction) {
      final action = (left ?? right)!;
      return SizedBox(
        height: 50,
        child: Semantics(
          button: true,
          label: action.label,
          excludeSemantics: true,
          child: Material(
            color: EgBrightness.pick(
              const Color(0xDBFFFFFF),
              const Color(0xDB1F1F1F),
            ),
            shape: StadiumBorder(
              side: BorderSide(
                color: EgBrightness.pick(
                  const Color(0xFFBFD8DF),
                  EgTokens.darkBorderToggle,
                ),
              ),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: action.onPressed,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  if (action.icon != null)
                    Icon(action.icon, size: 18, color: KitColors.accentDark),
                  Flexible(
                    child: Text(
                      action.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: KitColors.accentDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: EgBrightness.pick(
              const Color(0xB8FFFFFF),
              const Color(0xB81F1F1F),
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
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                spacing: 2,
                children: [
                  if (note != null)
                    Flexible(
                      flex: 0,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: Padding(
                          padding: const EdgeInsets.only(left: 14, right: 4),
                          child: note,
                        ),
                      ),
                    ),
                  if (left != null) _Secondary(action: left!),
                  if (hasPrimary)
                    Expanded(
                      child: KitButton(
                        label: primaryLabel!,
                        onPressed: onPrimary,
                        busy: primaryBusy,
                        icon: primaryIcon,
                        expanded: true,
                      ),
                    )
                  else
                    const Spacer(),
                  if (right != null) _Secondary(action: right!),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Solo({
  required final String label,
  required final VoidCallback? onPressed,
  required final bool busy,
  required final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: enabled ? KitColors.accentFill : KitColors.disabledFill,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? onPressed : null,
          child: Center(
            child: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: KitColors.onAccent,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      if (icon != null)
                        Icon(
                          icon,
                          size: 18,
                          color: enabled
                              ? KitColors.onAccent
                              : KitColors.disabledText,
                        ),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: enabled
                                ? KitColors.onAccent
                                : KitColors.disabledText,
                          ),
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

class const _Secondary({required final KitDockAction action})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = action.onPressed != null;
    final tone = enabled ? KitColors.accentDark : KitColors.disabledText;
    return Semantics(
      button: true,
      enabled: enabled,
      label: action.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: action.onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, maxWidth: 86),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (action.icon != null)
                  Icon(action.icon, size: 16, color: tone),
                Text(
                  action.label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 12 / 11,
                    fontWeight: FontWeight.w600,
                    color: tone,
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

/// Compteur du pied des formulaires : « 2 champs requis ».
class const KitDockCounter({
  super.key,
  required final int count,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count $label',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 15,
              height: 18 / 15,
              fontWeight: FontWeight.w600,
              color: KitColors.text,
            ),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: KitText.tiny.copyWith(height: 13 / 11),
          ),
        ],
      ),
    );
  }
}
