import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_style.dart';
import '../../models/unit_choice.dart';

/// Ligne radio d'un logement (.ur) ; un logement occupé est atténué et
/// ne se choisit pas.
class const UnitChoiceRow({
  super.key,
  required final UnitChoiceUnit unit,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  String get _sub {
    if (unit.free) return unit.detail;
    final until = unit.busyUntil;
    if (until != null) return 'Occupé jusqu’au ${Formatters.dateLong(until)}';
    final since = unit.busySince;
    return since == null
        ? 'Occupé'
        : 'Occupé depuis le ${Formatters.dateLong(since)}';
  }

  @override
  Widget build(BuildContext context) {
    final free = unit.free;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: free,
      label: '${unit.name}, ${unit.detail}, ${free ? 'libre' : 'occupé'}',
      excludeSemantics: true,
      onTap: free ? onTap : null,
      child: Opacity(
        opacity: free ? 1 : .55,
        child: InkWell(
          onTap: free ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                spacing: 10,
                children: [
                  _Radio(selected: selected),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unit.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KitText.title.copyWith(
                            fontSize: 13,
                            height: 18 / 13,
                          ),
                        ),
                        Text(
                          _sub,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: KitText.tiny.copyWith(color: KitColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    free ? 'Libre' : 'Occupé',
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w600,
                      color: free ? KitColors.okDark : KitColors.muted,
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

class const _Radio({required final bool selected}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? KitColors.accentFill : null,
        border: Border.all(
          color: selected ? KitColors.accent : KitColors.control,
          width: 1.5,
        ),
      ),
      child: selected
          ? const Icon(KitIcons.check, size: 14, color: KitColors.onAccent)
          : null,
    );
  }
}
