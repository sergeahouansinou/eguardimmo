import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';
import 'lot_controls.dart';
import 'lot_icons.dart';

/// Vignette carrée d'une photo du lot : suppression en haut à droite, rang
/// en bas à gauche.
class const LotPhotoSquare({
  super.key,
  required final String? path,
  required final String label,
  required final int index,
  required final int total,
  required final VoidCallback onOpen,
  final VoidCallback? onDelete,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Stack(
      fit: StackFit.expand,
      children: [
        LotPhotoImage(path: path, label: label, icon: 30, cacheWidth: 360),
        Positioned.fill(
          child: Semantics(
            container: true,
            button: true,
            label: 'Agrandir la photo $index',
            excludeSemantics: true,
            child: InkWell(onTap: onOpen),
          ),
        ),
        if (onDelete != null)
          Positioned(
            top: 6,
            right: 6,
            child: Semantics(
              container: true,
              button: true,
              label: 'Supprimer la photo $index',
              excludeSemantics: true,
              child: Material(
                color: lotPillVeil,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onDelete,
                  child: const SizedBox.square(
                    dimension: 28,
                    child: Icon(
                      LotIcons.trash,
                      size: 16,
                      color: AgColors.onAccent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: 6,
          bottom: 6,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: LotPhotoPill(
                text: '$index/$total',
                height: 22,
                fontSize: 11,
                lineHeight: 22,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Carte plein format de la galerie : photo principale et position.
class const LotPhotoCard({
  super.key,
  required final String? path,
  required final String label,
  required final int index,
  required final int total,
  required final bool isMain,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 358 / 220,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          LotPhotoImage(path: path, label: label, icon: 56),
          Positioned.fill(
            child: Semantics(
              container: true,
              button: true,
              label: 'Agrandir la photo $index',
              excludeSemantics: true,
              child: InkWell(onTap: onOpen),
            ),
          ),
          if (isMain)
            const Positioned(
              top: 8,
              left: 8,
              child: IgnorePointer(child: LotPhotoBadge('Photo principale')),
            ),
          Positioned(
            right: 8,
            bottom: 8,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: LotPhotoPill(
                  text: '$index / $total',
                  icon: LotIcons.zoom,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
