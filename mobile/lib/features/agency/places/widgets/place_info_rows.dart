import 'package:flutter/material.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';

class const PlaceInfoRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final String value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Icon(icon, size: 18, color: AgColors.accentDark),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AgText.tiny),
                Text(value, style: AgText.of(14, 20, weight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class const PlaceLinkRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final String? badge,
}) extends StatelessWidget {
  static TextStyle get _labelStyle =>
      AgText.of(14, 20, weight: FontWeight.w500);
  static TextStyle get _badgeStyle =>
      AgText.of(12, 16, weight: FontWeight.w600, color: AgColors.successDark);

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(14) > 20;
    return Semantics(
      button: true,
      label: badge == null ? label : '$label, $badge',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Icon(icon, size: 18, color: AgColors.accentDark),
                ),
                if (stacked)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: _labelStyle),
                        if (badge case final text?)
                          Text(text, style: _badgeStyle),
                      ],
                    ),
                  )
                else ...[
                  Expanded(child: Text(label, style: _labelStyle)),
                  if (badge case final text?) Text(text, style: _badgeStyle),
                ],
                Icon(AgIcons.chevron, size: 16, color: AgColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
