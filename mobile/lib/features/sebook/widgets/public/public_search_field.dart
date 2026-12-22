import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'public_style.dart';

/// Champ de recherche de la maquette (`.srch`) : 40 px, fiche blanche,
/// loupe de 18 px.
class const PublicSearchField({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  required final String label,
  required final ValueChanged<String> onChanged,
  final int maxLength = 80,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: PublicLayout.controlHeight,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: HomeColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PublicColors.border),
      ),
      child: Row(
        spacing: 8,
        children: [
          const ExcludeSemantics(
            child: Icon(PublicIcons.search, size: 18, color: HomeColors.muted),
          ),
          Expanded(
            child: Semantics(
              label: label,
              textField: true,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                maxLength: maxLength,
                textInputAction: TextInputAction.search,
                style: const TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  color: HomeColors.text,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  semanticCounterText: '',
                  counterText: '',
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  hintStyle: const TextStyle(color: HomeColors.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
