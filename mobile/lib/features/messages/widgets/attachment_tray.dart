import 'package:flutter/material.dart';

import '../../../core/services/attachment_picker.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/attachment_rules.dart';

/// Plateau `.att` des pièces d'un message en préparation : une vignette de
/// 58 px par fichier avec son retrait, et un bouton pointillé pour en
/// ajouter tant que la limite n'est pas atteinte.
class const AttachmentTray({
  super.key,
  required final List<PickedAttachment> files,
  required final ValueChanged<PickedAttachment> onRemove,
  required final VoidCallback onAdd,
  final bool enabled = true,
}) extends StatelessWidget {
  static const tile = 58.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Pièces à envoyer',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final file in files)
                _Tile(
                  file: file,
                  onRemove: enabled ? () => onRemove(file) : null,
                ),
              if (files.length < AttachmentRules.maxFiles)
                Semantics(
                  button: true,
                  label: 'Ajouter une pièce',
                  excludeSemantics: true,
                  child: PlancheTappable(
                    onTap: enabled ? onAdd : null,
                    minWidth: tile,
                    minHeight: tile,
                    focusRadius: 12,
                    builder: (context, pressed) => Container(
                      width: tile,
                      height: tile,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: pressed
                            ? PlancheColors.pressed
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: PlancheColors.box),
                      ),
                      child: const Icon(
                        PlancheIcons.plus,
                        size: 22,
                        color: PlancheColors.accentDark,
                      ),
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

class const _Tile({
  required final PickedAttachment file,
  required final VoidCallback? onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final image = file.mimeType.startsWith('image/');
    return SizedBox(
      width: AttachmentTray.tile + 8,
      height: AttachmentTray.tile + 8,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: Tooltip(
              message: file.name,
              child: Container(
                width: AttachmentTray.tile,
                height: AttachmentTray.tile,
                decoration: BoxDecoration(
                  color: PlancheColors.accentTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: image
                    ? Image.memory(
                        file.bytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const Icon(
                          PlancheIcons.photo,
                          color: PlancheColors.accent,
                        ),
                      )
                    : Icon(
                        PlancheIcons.of(0xf62d),
                        size: 24,
                        color: PlancheColors.accent,
                      ),
              ),
            ),
          ),
          Positioned(
            right: -6,
            top: -6,
            child: PlancheIconButton(
              icon: PlancheIcons.xmark,
              label: 'Retirer ${file.name}',
              iconSize: 14,
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
