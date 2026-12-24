import 'package:flutter/material.dart';

import '../../kit/kit_buttons.dart';
import '../../kit/kit_style.dart';
import 'reservation_icons.dart';

/// Nombre de voyageurs (.stp) : moins, valeur, plus, borné par l'hébergement.
class const ReservationGuestsStepper({
  super.key,
  required final int guests,
  required final int max,
  required final ValueChanged<int> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 44),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nombre de voyageurs',
                style: KitText.title.copyWith(fontSize: 13),
              ),
              Text('Maximum $max pour cet hébergement', style: KitText.tiny),
            ],
          ),
        ),
        KitIconButton(
          icon: ReservationIcons.previous,
          tooltip: 'Un voyageur de moins',
          size: 18,
          color: KitColors.text2,
          onPressed: guests > 1 ? () => onChanged(guests - 1) : null,
        ),
        SizedBox(
          width: 36,
          child: Semantics(
            label: 'Voyageurs',
            value: '$guests',
            excludeSemantics: true,
            child: Text(
              '$guests',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: KitColors.text,
              ),
            ),
          ),
        ),
        KitIconButton(
          icon: KitIcons.plus,
          tooltip: 'Un voyageur de plus',
          size: 18,
          color: KitColors.text2,
          onPressed: guests < max ? () => onChanged(guests + 1) : null,
        ),
      ],
    ),
  );
}
