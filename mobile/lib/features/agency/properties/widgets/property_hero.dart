import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../ui/ag_style.dart';
import 'lot_controls.dart';
import 'lot_icons.dart';

/// Bandeau photo de 210 px : état du bien en haut à gauche, position dans la
/// série en bas à droite ; toucher l'image ouvre la galerie.
class const PropertyHero({
  super.key,
  required final String name,
  required final String? coverPath,
  required final int photoCount,
  required final List<(String, bool)> badges,
  required final VoidCallback onOpenGallery,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 210,
    child: Stack(
      fit: StackFit.expand,
      children: [
        LotPhotoImage(path: coverPath, label: 'Photo du bien $name'),
        Semantics(
          button: true,
          label: 'Voir les photos',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenGallery,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.center,
                  colors: [Color(0x7314202A), Color(0x0014202A)],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 10,
          top: 10,
          right: 10,
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final (label, dark) in badges)
                _HeroBadge(label: label, dark: dark),
            ],
          ),
        ),
        if (photoCount > 0)
          Positioned(
            right: 10,
            bottom: 10,
            child: IgnorePointer(
              child: LotPhotoPill(
                text: '1 / $photoCount',
                icon: LotIcons.gallery,
                height: 24,
                lineHeight: 16,
              ),
            ),
          ),
      ],
    ),
  );
}

class const _HeroBadge({required final String label, required final bool dark})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: dark
          ? AgColors.nightFill
          : EgBrightness.pick(const Color(0xEBFFFFFF), const Color(0xEB1F1F1F)),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AgText.of(
        12,
        16,
        weight: FontWeight.w600,
        color: dark ? AgColors.onAccent : AgColors.text,
      ),
    ),
  );
}
