import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';
import 'paper_style.dart';

/// Note discrète des écrans de pièces : icône de 14 collée en haut, texte 12/16.
class const PaperNote({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        const ExcludeSemantics(
          child: SizedBox(
            height: 14,
            child: Icon(PaperIcons.note, size: 14, color: HomeColors.muted),
          ),
        ),
        Expanded(child: Text(text, style: SpText.support)),
      ],
    );
  }
}
