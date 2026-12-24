import 'package:flutter/material.dart';

import '../../../core/services/photo_picker.dart';
import '../../spaces/widgets/space_sheet.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';

/// Puces à retour à la ligne : 30 px, sélection en accent.
class const SpChipWrap({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < labels.length; i++)
          Semantics(
            button: true,
            selected: i == selected,
            label: labels[i],
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => onSelected(i),
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == selected
                      ? HomeColors.accentTint
                      : HomeColors.white,
                  border: Border.all(
                    color: i == selected
                        ? HomeColors.accent
                        : HomeColors.control,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: i == selected
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: i == selected
                        ? HomeColors.accentDark
                        : HomeColors.text2,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class const FastFill({
  super.key,
  required final VoidCallback onPhoto,
  required final VoidCallback onRepeat,
  required final String? message,
  required final VoidCallback onUndo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Remplir plus vite',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: _Quick(
                  icon: SpIcons.camera,
                  label: 'Photo',
                  onTap: onPhoto,
                ),
              ),
              Expanded(
                child: _Quick(
                  icon: SpIcons.repeat,
                  label: 'Déjà signalé',
                  onTap: onRepeat,
                ),
              ),
            ],
          ),
          if (message != null)
            Semantics(
              liveRegion: true,
              child: Row(
                spacing: 6,
                children: [
                  const Icon(
                    SpIcons.hint,
                    size: 14,
                    color: HomeColors.accentDark,
                  ),
                  Expanded(child: Text(message!, style: SpText.support)),
                  GestureDetector(
                    onTap: onUndo,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Annuler',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: HomeColors.accentDark,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class const _Quick({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: HomeColors.white,
            border: Border.all(color: HomeColors.control),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Icon(icon, size: 16, color: HomeColors.accentDark),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Photos du signalement : vignettes retirables et tuile « Ajouter ».
class const PhotoGrid({
  super.key,
  required final List<PickedPhoto> photos,
  required final int max,
  required final VoidCallback onAdd,
  required final ValueChanged<int> onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final full = photos.length >= max;
    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (var i = 0; i < photos.length; i++)
          Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  photos[i].bytes,
                  fit: BoxFit.cover,
                  cacheWidth: 300,
                  semanticLabel: 'Photo ${i + 1}',
                  errorBuilder: (_, _, _) => const ColoredBox(
                    color: HomeColors.accentTint,
                    child: Icon(SpIcons.image, color: HomeColors.accentDark),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Semantics(
                  button: true,
                  label: 'Retirer la photo ${i + 1}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => onRemove(i),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Color(0xB314202A),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        SpIcons.close,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        Semantics(
          button: true,
          enabled: !full,
          label: 'Ajouter une photo',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: full ? null : onAdd,
            child: Container(
              decoration: BoxDecoration(
                color: HomeColors.white,
                border: Border.all(color: HomeColors.control),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 4,
                children: [
                  Icon(
                    SpIcons.camera,
                    size: 22,
                    color: full ? HomeColors.muted : HomeColors.accentDark,
                  ),
                  Text('Ajouter', style: SpText.tiny),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> showUrgencySheet(
  BuildContext context, {
  required Urgency selected,
  required ValueChanged<Urgency> onPick,
}) => showSpSheet(
  context,
  title: 'Niveau d’urgence',
  options: [
    for (final urgency in Urgency.values)
      Builder(
        builder: (sheet) => InkWell(
          onTap: () {
            onPick(urgency);
            Navigator.of(sheet).pop();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 12,
                children: [
                  Icon(SpIcons.warning, size: 20, color: urgencyColor(urgency)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          urgency.label,
                          style: SpText.strong.copyWith(fontSize: 14),
                        ),
                        Text(urgency.hint, style: SpText.tiny),
                      ],
                    ),
                  ),
                  if (urgency == selected)
                    const Icon(
                      SpIcons.check,
                      size: 18,
                      color: HomeColors.accent,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
  ],
);

Color urgencyColor(Urgency urgency) => switch (urgency) {
  Urgency.urgent => HomeColors.error,
  Urgency.soon => const Color(0xFF7FB8C7),
  Urgency.normal => const Color(0xFF7F9195),
};

Future<void> showPhotoSourceSheet(
  BuildContext context, {
  required ValueChanged<PhotoSource> onPick,
}) => showSpSheet(
  context,
  title: 'Ajouter une photo',
  options: [
    for (final (source, label, icon) in [
      (PhotoSource.camera, 'Prendre une photo', SpIcons.camera),
      (PhotoSource.gallery, 'Choisir dans la photothèque', SpIcons.image),
    ])
      Builder(
        builder: (sheet) => SpSheetOption(
          icon: icon,
          label: label,
          onTap: () {
            Navigator.of(sheet).pop();
            onPick(source);
          },
        ),
      ),
  ],
);
