import 'package:flutter/material.dart';

import '../../viewmodels/place_search_viewmodel.dart';
import 'home_style.dart';

/// Champ de recherche de lieu de l'accueil (fiche blanche, filet de contrôle).
class const HomeSearchField({
  super.key,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
  required final VoidCallback onSubmitted,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: HomeColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: HomeColors.control),
      ),
      child: Row(
        spacing: 8,
        children: [
          const ExcludeSemantics(
            child: Icon(HomeIcons.search, size: 18, color: HomeColors.muted),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              onSubmitted: (_) => onSubmitted(),
              textInputAction: TextInputAction.search,
              maxLength: PlaceSearchViewModel.maxLength,
              style: const TextStyle(
                fontSize: 15,
                height: 20 / 15,
                color: HomeColors.text,
              ),
              decoration: const InputDecoration(
                hintText: 'Rechercher une ville, un code postal…',
                semanticCounterText: '',
                counterText: '',
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
                hintStyle: TextStyle(color: HomeColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
