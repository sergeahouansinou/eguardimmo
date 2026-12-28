import 'package:flutter/material.dart';

import '../../../core/services/photo_picker.dart';
import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../spaces/widgets/space_sheet.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';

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
                  Icon(SpIcons.hint, size: 14, color: HomeColors.accentDark),
                  Expanded(child: Text(message!, style: SpText.support)),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onUndo,
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 44,
                        minWidth: 44,
                      ),
                      alignment: Alignment.center,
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
            color: HomeColors.card,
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
                  style: TextStyle(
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
                  errorBuilder: (_, _, _) => ColoredBox(
                    color: HomeColors.accentTint,
                    child: Icon(SpIcons.image, color: HomeColors.accentDark),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: Semantics(
                  button: true,
                  label: 'Retirer la photo ${i + 1}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onRemove(i),
                    child: const SizedBox.square(
                      dimension: 44,
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xB314202A),
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox.square(
                            dimension: 24,
                            child: Icon(
                              SpIcons.close,
                              size: 12,
                              color: Colors.white,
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
          enabled: !full,
          label: 'Ajouter une photo',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: full ? null : onAdd,
            child: Container(
              decoration: BoxDecoration(
                color: HomeColors.card,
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
              padding: const EdgeInsets.symmetric(horizontal: 10),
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
                    Icon(SpIcons.check, size: 18, color: HomeColors.accent),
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
  Urgency.normal => EgBrightness.pick(
    const Color(0xFF7F9195),
    EgTokens.darkTextSubtle,
  ),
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
