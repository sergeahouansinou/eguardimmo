import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';
import 'owner_icons.dart';

/// Aucun bien à afficher : pastille, titre et phrase d'aide.
class const PropertyEmpty({super.key, required final String message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: SpColors.infoTint,
              ),
              child: const Icon(
                OwnerIcons.properties,
                size: 32,
                color: HomeColors.accent,
              ),
            ),
          ),
          const Text(
            'Aucun bien trouvé',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 20 / 15,
              fontWeight: FontWeight.w600,
              color: HomeColors.text,
            ),
          ),
          Text(message, textAlign: TextAlign.center, style: SpText.support),
        ],
      ),
    );
  }
}
