import 'package:flutter/material.dart';

import '../../../../../core/widgets/dashed_frame.dart';
import '../../../kit/kit_style.dart';
import 'import_icons.dart';

/// Zone de choix du fichier (.drop) : pointillée tant qu'aucun fichier n'est
/// choisi, puis nom, taille et nombre de lignes.
class const ImportFileDrop({
  super.key,
  required final String? name,
  required final String? summary,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final chosen = name != null;
    final content = Padding(
      padding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 96),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            Icon(
              chosen ? ImportIcons.sheet : ImportIcons.upload,
              size: 34,
              color: KitColors.accentDark,
            ),
            Text(
              name ?? 'Choisir un fichier XLSX ou CSV',
              textAlign: TextAlign.center,
              style: KitText.title.copyWith(color: KitColors.accentDark),
            ),
            Text(
              summary ?? 'Depuis le téléphone, Drive ou les e-mails',
              textAlign: TextAlign.center,
              style: KitText.tiny,
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      label: chosen ? '$name, $summary' : 'Choisir un fichier XLSX ou CSV',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: chosen
            ? DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: KitColors.accent, width: 1.5),
                ),
                child: SizedBox(width: double.infinity, child: content),
              )
            : DashedFrame(
                color: KitColors.accent,
                fill: KitColors.white,
                radius: 12,
                dash: 4.5,
                gap: 3,
                strokeWidth: 1.5,
                child: SizedBox(width: double.infinity, child: content),
              ),
      ),
    );
  }
}
