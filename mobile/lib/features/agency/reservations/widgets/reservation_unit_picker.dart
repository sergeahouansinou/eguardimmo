import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../models/reservation_unit.dart';

/// Choix de l'hébergement (.opt) : une ligne radio par logement réservable.
class const ReservationUnitPicker({
  super.key,
  required final List<ReservationUnit> units,
  required final String? selectedRef,
  required final ValueChanged<ReservationUnit> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Hébergement',
    container: true,
    child: KitRegister(
      children: [
        for (final unit in units)
          _UnitRow(
            unit: unit,
            width: MediaQuery.sizeOf(context).width,
            selected: unit.ref == selectedRef,
            onTap: () => onSelected(unit),
          ),
      ],
    ),
  );
}

class const _UnitRow({
  required final ReservationUnit unit,
  required final double width,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final price =
        '${Formatters.moneyCompact(unit.nightly.minor, currency: unit.nightly.currency)} / nuit';
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: '${unit.title}, ${unit.subtitle}, $price',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              spacing: 10,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: selected ? KitColors.accentFill : null,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? KitColors.accent : KitColors.control,
                      width: 1.5,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          KitIcons.check,
                          size: 12,
                          color: KitColors.onAccent,
                        )
                      : null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unit.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.title.copyWith(fontSize: 13),
                      ),
                      Text(
                        unit.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.tiny,
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: width * .45),
                  child: Text(
                    price,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KitText.title.copyWith(fontSize: 13),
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
