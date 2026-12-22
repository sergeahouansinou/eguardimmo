import 'package:flutter/material.dart';

import '../../kit/kit_style.dart';
import '../models/lead_enums.dart';
import 'lead_icons.dart';

class const LeadAvatar({
  super.key,
  required final String initials,
  required final LeadStatus status,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: status == LeadStatus.fresh
            ? const Color(0x241A6F84)
            : KitColors.accentTint,
        border: Border.all(color: const Color(0xFFBFD8DF), width: 1.5),
      ),
      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: KitColors.accentDark,
        ),
      ),
    ),
  );
}

Color leadStatusColor(LeadStatus status) =>
    status == LeadStatus.fresh ? KitColors.accentDark : KitColors.okDark;

class const LeadBadges({super.key, required final List<(String, Color)> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 5,
    children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0)
          const Text(
            '·',
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF9AAAAE),
            ),
          ),
        Text(
          items[i].$1,
          style: TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w600,
            color: items[i].$2,
          ),
        ),
      ],
    ],
  );
}

class const LeadThumb({super.key, final double size = 44})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEDF5F7), Color(0xFFDCE9ED)],
        ),
      ),
      child: Icon(
        LeadIcons.home,
        size: size * .46,
        color: KitColors.accent.withValues(alpha: .55),
      ),
    ),
  );
}

class const LeadChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEDF5F7) : KitColors.white,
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
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? KitColors.accentDark : KitColors.text2,
          ),
        ),
      ),
    ),
  );
}

class const LeadChipRow({super.key, required final List<LeadChip> chips})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SizedBox(
      height: 30,
      child: OverflowBox(
        minWidth: box.maxWidth + 28,
        maxWidth: box.maxWidth + 28,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(spacing: 6, children: chips),
        ),
      ),
    ),
  );
}
