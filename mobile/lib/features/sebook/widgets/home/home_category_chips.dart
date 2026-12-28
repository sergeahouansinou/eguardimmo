import 'package:flutter/material.dart';

import 'home_style.dart';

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
                : HomeColors.card,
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
