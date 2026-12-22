import 'package:flutter/material.dart';

import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_extra_icons.dart';
import '../models/place_suggestion.dart';

class const PlaceSuggestionsList({
  super.key,
  required final List<PlaceSuggestion> suggestions,
  required final ValueChanged<PlaceSuggestion> onPick,
  required final VoidCallback onManual,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AgColors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AgColors.control),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (suggestions.isEmpty) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Aucune suggestion',
                    style: AgText.of(13, 18, color: AgColors.muted),
                  ),
                ),
              ),
            ),
            const AgHairline(),
            InkWell(
              onTap: onManual,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    spacing: 10,
                    children: [
                      const Icon(
                        AgExtraIcons.edit,
                        size: 18,
                        color: AgColors.accentDark,
                      ),
                      Expanded(
                        child: Text(
                          'Saisir l’adresse manuellement',
                          style: AgText.of(
                            13,
                            18,
                            weight: FontWeight.w600,
                            color: AgColors.accentDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else
            for (var i = 0; i < suggestions.length; i++) ...[
              if (i > 0) const AgHairline(),
              InkWell(
                onTap: () => onPick(suggestions[i]),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      spacing: 10,
                      children: [
                        const Icon(
                          AgExtraIcons.mapPin,
                          size: 18,
                          color: AgColors.accent,
                        ),
                        Expanded(
                          child: Text(
                            suggestions[i].city,
                            style: AgText.of(13, 18),
                          ),
                        ),
                        Text(suggestions[i].postalCode, style: AgText.small),
                      ],
                    ),
                  ),
                ),
              ),
            ],
        ],
      ),
    ),
  );
}
