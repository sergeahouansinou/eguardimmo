import 'package:flutter/material.dart';

import '../../../kit/kit_fields.dart';
import '../../../kit/kit_style.dart';
import 'opening_icons.dart';

/// Bandeau d'information (.bl) : fond d'accent pâle, icône et message.
class const OpeningBanner({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: KitColors.accentTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          spacing: 8,
          children: [
            const Icon(
              OpeningIcons.info,
              size: 18,
              color: KitColors.accentDark,
            ),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w500,
                  color: KitColors.accentDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ligne « Reste dû repris au bail » sous le groupe de montants.
class const OpeningRest({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Reste dû repris au bail : $text',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: KitColors.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text('Reste dû repris au bail', style: KitText.sub),
              ),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  fontWeight: FontWeight.w600,
                  color: KitColors.text,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Note libre : zone de texte et compteur « n / 500 ».
class const OpeningNoteField({
  super.key,
  required final TextEditingController controller,
  required final int length,
  required final bool invalid,
  required final bool readOnly,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitTextField(
          controller: controller,
          hint: 'Optionnel…',
          semanticLabel: 'Note',
          maxLines: 3,
          readOnly: readOnly,
          invalid: invalid,
          onChanged: onChanged,
        ),
        Text('$length / 500', textAlign: TextAlign.right, style: KitText.tiny),
      ],
    );
  }
}
