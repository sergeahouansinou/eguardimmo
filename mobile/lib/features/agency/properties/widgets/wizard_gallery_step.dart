import 'package:flutter/material.dart';

import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../models/wizard_form.dart';
import '../services/listing_photos_service.dart';
import 'lot_controls.dart';
import 'lot_icons.dart';

class const WizardGalleryStep({
  super.key,
  required final List<WizardPhoto> photos,
  required final String? error,
  required final VoidCallback onAdd,
  required final ValueChanged<WizardPhoto> onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Text(
        '${photos.length} / ${ListingPhotosService.maxPerListing} photos · la '
        'première est l’image principale',
        style: AgText.of(13, 16, color: AgColors.muted),
      ),
      GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < photos.length; i++)
            _Tile(
              photo: photos[i],
              main: i == 0,
              onRemove: () => onRemove(photos[i]),
            ),
          if (photos.length < ListingPhotosService.maxPerListing)
            _AddTile(onTap: onAdd),
        ],
      ),
      if (error != null) AgFieldError(message: error!),
    ],
  );
}

class const _Tile({
  required final WizardPhoto photo,
  required final bool main,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius),
        child: photo.isRemote
            ? const LotPlaceholder()
            : Image.memory(
                photo.bytes,
                fit: BoxFit.cover,
                cacheWidth: 360,
                errorBuilder: (_, _, _) => const LotPlaceholder(),
                semanticLabel: 'Photo ${photo.name}',
              ),
      ),
      if (main)
        Positioned(
          left: 6,
          bottom: 6,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AgColors.accentFill,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                'Principale',
                style: AgText.of(
                  11,
                  14,
                  weight: FontWeight.w600,
                  color: AgColors.onAccent,
                ),
              ),
            ),
          ),
        ),
      if (photo.error != null)
        Positioned(
          left: 6,
          top: 6,
          child: Icon(LotIcons.alert, size: 18, color: AgColors.error),
        ),
      Positioned(
        right: 0,
        top: 0,
        child: Semantics(
          button: true,
          label: 'Supprimer la photo',
          excludeSemantics: true,
          child: InkWell(
            onTap: onRemove,
            child: SizedBox.square(
              dimension: 44,
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: AgColors.inkFill,
                    child: Icon(
                      AgIcons.close,
                      size: 14,
                      color: AgColors.onAccent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class const _AddTile({required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ajouter des photos',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AgLayout.radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AgColors.card,
          borderRadius: BorderRadius.circular(AgLayout.radius),
          border: Border.all(color: AgColors.accent),
        ),
        child: Center(
          child: Icon(AgIcons.add, size: 28, color: AgColors.accent),
        ),
      ),
    ),
  );
}
