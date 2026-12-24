import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';
import 'paper_style.dart';

/// État vide des écrans de pièces : pastille de 72, titre 15 et phrase 12.
class const PaperEmpty({
  super.key,
  required final String title,
  required final String message,
}) extends StatelessWidget {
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
                PaperIcons.emptyFolder,
                size: 32,
                color: HomeColors.accent,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                height: 20 / 15,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
              ),
            ),
          ),
          Text(message, textAlign: TextAlign.center, style: SpText.support),
        ],
      ),
    );
  }
}
