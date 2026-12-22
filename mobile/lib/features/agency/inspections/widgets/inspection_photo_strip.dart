import 'package:flutter/material.dart';

import '../../../../core/widgets/dashed_frame.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection_commands.dart';

/// Bandeau de photos de l'élément (`.strip`) : vignettes de 80 px à retirer,
/// puis la case « Ajouter » en pointillés.
class const InspectionPhotoStrip({
  super.key,
  required final List<ElementPhotoUpload> photos,
  required final ValueChanged<int> onRemove,
  required final VoidCallback onAdd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      spacing: 8,
      children: [
        for (var i = 0; i < photos.length; i++)
          Stack(
            children: [
              PlancheThumb(
                size: 80,
                radius: 12,
                child: Image.memory(
                  photos[i].bytes,
                  fit: BoxFit.cover,
                  cacheWidth: 240,
                  semanticLabel: 'Photo ${i + 1}',
                  errorBuilder: (_, _, _) => const Icon(
                    PlancheIcons.warning,
                    color: PlancheColors.muted,
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: Tooltip(
                  message: 'Retirer la photo ${i + 1}',
                  child: Semantics(
                    button: true,
                    label: 'Retirer la photo ${i + 1}',
                    excludeSemantics: true,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => onRemove(i),
                      child: const SizedBox.square(
                        dimension: 40,
                        child: Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: EdgeInsets.all(4),
                            child: CircleAvatar(
                              radius: 12,
                              backgroundColor: Color(0x9914202A),
                              child: Icon(
                                PlancheIcons.close,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        Semantics(
          button: true,
          label: 'Ajouter une photo',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onAdd,
            child: SizedBox.square(
              dimension: 80,
              child: DashedFrame(
                color: PlancheColors.accent,
                fill: const Color(0x0F1A6F84),
                radius: 12,
                strokeWidth: 1.5,
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      Icon(
                        PlancheIcons.camera,
                        size: 24,
                        color: PlancheColors.accentDark,
                      ),
                      Text(
                        'Ajouter',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: PlancheColors.accentDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
