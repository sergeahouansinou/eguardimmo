import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../../core/theme/brightness.dart';
import '../../../kit/kit_style.dart';

class const LeaseDockItem({
  required final String label,
  required final IconData icon,
  required final VoidCallback? onPressed,
}) {}

/// Pied à trois actions de même poids (.dock) : capsule de verre, icône au
/// dessus d'un libellé de 11 px.
class const LeaseDock({super.key, required final List<LeaseDockItem> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(29),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: EgBrightness.pick(
              const Color(0xB8FFFFFF),
              const Color(0xB81F1F1F),
            ),
            borderRadius: BorderRadius.circular(29),
            border: Border.all(
              color: EgBrightness.pick(
                const Color(0x1F14202A),
                const Color(0x1FFFFFFF),
              ),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  for (final item in items)
                    Expanded(child: _Action(item: item)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Action({required final LeaseDockItem item})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = item.onPressed != null;
    final tone = enabled ? KitColors.accentDark : KitColors.disabledText;
    return Semantics(
      button: true,
      enabled: enabled,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: item.onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 1,
              children: [
                Icon(item.icon, size: 18, color: tone),
                Text(
                  item.label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 13 / 11,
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
