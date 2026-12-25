import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'space_style.dart';

class const DockAction({
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
}) {}

/// Capsule de verre en pied d'écran : actions secondaires à gauche (icône et
/// libellé de 11 px), bouton principal au centre, action à risque à droite.
/// Un bouton seul s'affiche sans capsule.
class const SpDock({
  super.key,
  required final DockAction primary,
  final List<DockAction> secondary = const [],
  final DockAction? danger,
  final bool primaryDanger = false,
  final bool primaryDisabled = false,
  final String? hint,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final alone = secondary.isEmpty && danger == null && hint == null;
    final button = _Primary(
      action: primary,
      outlineDanger: primaryDanger,
      disabled: primaryDisabled,
    );
    if (alone) return button;
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: EgBrightness.pick(
                const Color(0x1F14202A),
                const Color(0x1FFFFFFF),
              ),
            ),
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
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(
              spacing: 2,
              children: [
                if (hint != null)
                  Flexible(
                    flex: 0,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 112),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 14, right: 10),
                        child: Text(
                          hint!,
                          style: TextStyle(
                            fontSize: 11,
                            height: 14 / 11,
                            color: HomeColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                for (final action in secondary) _Side(action: action),
                Expanded(
                  child: _Primary(
                    action: primary,
                    outlineDanger: primaryDanger,
                    disabled: primaryDisabled,
                    compact: true,
                  ),
                ),
                if (danger != null) _Side(action: danger!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Primary({
  required final DockAction action,
  required final bool outlineDanger,
  required final bool disabled,
  final bool compact = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inactive = disabled || action.onPressed == null;
    final Color fill;
    final Color ink;
    BorderSide side = BorderSide.none;
    if (inactive) {
      fill = EgBrightness.pick(
        const Color(0xFFE3EAEC),
        EgTokens.darkBgDisabled,
      );
      ink = SpColors.arrow;
    } else if (outlineDanger) {
      fill = HomeColors.card;
      ink = HomeColors.error;
      side = BorderSide(
        color: EgBrightness.pick(
          const Color(0xFFE4B8B3),
          EgTokens.darkDangerBorder,
        ),
      );
    } else {
      fill = HomeColors.accentFill;
      ink = HomeColors.onAccent;
    }
    return Semantics(
      button: true,
      enabled: !inactive,
      label: action.label,
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: side,
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onTap: inactive ? null : action.onPressed,
          child: SizedBox(
            height: 40,
            width: compact ? null : double.infinity,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  if (action.icon != null && !compact)
                    Icon(action.icon, size: 16, color: ink),
                  Flexible(
                    child: Text(
                      action.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 13 : 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Side({required final DockAction action}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ink = action.danger ? HomeColors.error : HomeColors.accentDark;
    return Semantics(
      button: true,
      enabled: action.onPressed != null,
      label: action.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: action.onPressed,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: 64,
            maxWidth: action.danger ? 104 : 86,
          ),
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (action.icon != null)
                    Icon(action.icon, size: 16, color: ink),
                  Text(
                    action.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      height: 12 / 11,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
