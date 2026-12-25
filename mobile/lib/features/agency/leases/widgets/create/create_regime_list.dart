import 'package:flutter/material.dart';

import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_regime.dart';
import '../../models/lease_regime_text.dart';

/// Types de bail du lot : registre blanc, une ligne par régime, coche ronde.
class const CreateRegimeList({
  super.key,
  required final List<Regime> regimes,
  required final String? selectedKey,
  required final ValueChanged<Regime> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitRegister(
    children: [
      for (final regime in regimes)
        _RegimeRow(
          regime: regime,
          selected: regime.key == selectedKey,
          onTap: () => onSelected(regime),
        ),
    ],
  );
}

class const _RegimeRow({
  required final Regime regime,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    inMutuallyExclusiveGroup: true,
    selected: selected,
    label: '${regime.title}. ${regime.summary}',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              _Radio(selected: selected),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      regime.title,
                      style: TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        fontWeight: FontWeight.w600,
                        color: KitColors.text,
                      ),
                    ),
                    Text(regime.summary, style: KitText.tiny),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class const _Radio({required final bool selected}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selected ? KitColors.accentFill : KitColors.card,
      border: Border.all(
        color: selected ? KitColors.accent : KitColors.control,
        width: 1.5,
      ),
    ),
    child: SizedBox.square(
      dimension: 22,
      child: selected
          ? const Icon(KitIcons.check, size: 14, color: KitColors.onAccent)
          : null,
    ),
  );
}
