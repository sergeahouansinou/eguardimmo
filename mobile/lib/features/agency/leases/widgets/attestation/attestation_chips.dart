import 'package:flutter/material.dart';

import '../../../kit/kit_style.dart';
import '../../models/lease_attestation_tabs.dart';

/// Rangée défilante des types d'attestation (.fb .cat) : pastille de 30 px,
/// estompée quand le type n'est pas délivrable.
class const AttestationChips({
  super.key,
  required final AttestationTab selected,
  required final bool Function(AttestationTab tab) available,
  required final ValueChanged<AttestationTab> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: KitLayout.gutter - 10,
          vertical: 8,
        ),
        itemCount: AttestationTab.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, index) {
          final tab = AttestationTab.values[index];
          return _Chip(
            label: tab.label,
            selected: tab == selected,
            faded: !available(tab),
            onTap: () => onSelected(tab),
          );
        },
      ),
    );
  }
}

class const _Chip({
  required final String label,
  required final bool selected,
  required final bool faded,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: faded ? '$label, indisponible' : label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: faded ? .55 : 1,
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? KitColors.accentPale : KitColors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: selected ? KitColors.accent : KitColors.border,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? KitColors.accentDark : KitColors.text2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
