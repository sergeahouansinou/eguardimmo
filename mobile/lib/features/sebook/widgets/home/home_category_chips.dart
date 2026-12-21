import 'package:flutter/material.dart';

import '../../models/listing_enums.dart';
import 'home_style.dart';

/// Pastilles de catégorie en défilement horizontal : « Tout » puis une par
/// catégorie d'annonce.
class const HomeCategoryChips({
  super.key,
  required final ListingCategory? selected,
  required final ValueChanged<ListingCategory?> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final entries = <(String, ListingCategory?)>[
      ('Tous', null),
      for (final category in ListingCategory.values)
        (category.singular, category),
    ];
    return SizedBox(
      height: 30,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: HomeLayout.contentGutter,
        ),
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (label, category) = entries[index];
          return HomeChoiceChip(
            label: label,
            selected: selected == category,
            onTap: () => onSelected(category),
          );
        },
      ),
    );
  }
}

class const HomeChoiceChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
  final bool danger = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tone = danger ? HomeColors.error : HomeColors.accent;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? (danger ? const Color(0x14B42318) : HomeColors.chipSelected)
                : HomeColors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: selected ? tone : HomeColors.control),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              height: 20 / 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? (danger ? HomeColors.error : HomeColors.accentDark)
                  : HomeColors.text2,
            ),
          ),
        ),
      ),
    );
  }
}
