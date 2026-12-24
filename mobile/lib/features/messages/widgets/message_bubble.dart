import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/chat/attachment_preview_sheet.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/thread_message.dart';

/// Bulle `.bb` : sortante en teal (coin bas-droit à 2), entrante sans fond
/// (coin bas-gauche à 2). Images en vignettes, fichiers en lignes, heure et
/// double coche (pleine quand le message est lu).
class const MessageBubble({
  super.key,
  required final ThreadMessage message,
  required final bool read,
  required final Future<Uint8List> Function(ThreadAttachment attachment) load,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  bool get _out => message.mine;

  @override
  Widget build(BuildContext context) {
    final ink = _out ? PlancheColors.white : PlancheColors.text;
    final images = [
      for (final a in message.attachments)
        if (a.mimeType.startsWith('image/')) a,
    ];
    final files = [
      for (final a in message.attachments)
        if (!a.mimeType.startsWith('image/')) a,
    ];
    final removed = message.redacted;
    final time = Formatters.time(message.sentAt);
    final who = _out ? 'vous' : message.authorName;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
      bottomLeft: Radius.circular(_out ? 10 : 2),
      bottomRight: Radius.circular(_out ? 2 : 10),
    );
    return Align(
      alignment: _out ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .8,
        ),
        child: Semantics(
          container: true,
          button: onTap != null,
          label: 'Message de $who, $time',
          child: Material(
            color: _out ? PlancheColors.accent : Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: _out
                  ? BorderSide.none
                  : const BorderSide(color: PlancheColors.box),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    if (!removed && images.isNotEmpty)
                      _Pictures(images: images, load: load),
                    Opacity(
                      opacity: removed ? .8 : 1,
                      child: Text(
                        removed ? 'Message retiré' : message.body,
                        style: PlancheText.body.copyWith(
                          color: ink,
                          fontStyle: removed ? FontStyle.italic : null,
                        ),
                      ),
                    ),
                    if (!removed)
                      for (final file in files)
                        _FileLine(file: file, load: load, color: ink),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          Text(
                            time,
                            style: PlancheText.t3.copyWith(
                              color: ink.withValues(alpha: .75),
                            ),
                          ),
                          if (_out)
                            Opacity(
                              opacity: read ? 1 : .55,
                              child: Icon(
                                PlancheIcons.checkmark,
                                size: 13,
                                color: ink,
                                semanticLabel: read ? 'Lu' : 'Envoyé',
                              ),
                            ),
                          if (_out)
                            Opacity(
                              opacity: read ? 1 : .55,
                              child: Transform.translate(
                                offset: const Offset(-9, 0),
                                child: Icon(
                                  PlancheIcons.checkmark,
                                  size: 13,
                                  color: ink,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _preview(
  BuildContext context,
  ThreadAttachment attachment,
  Future<Uint8List> Function(ThreadAttachment) load,
) => showAttachmentPreview(
  context,
  name: attachment.name,
  mimeType: attachment.mimeType,
  sizeBytes: attachment.sizeBytes,
  load: () => load(attachment),
);

class const _Pictures({
  required final List<ThreadAttachment> images,
  required final Future<Uint8List> Function(ThreadAttachment) load,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final single = images.length == 1;
    return SizedBox(
      width: 210,
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final image in images)
            Semantics(
              button: true,
              label: 'Photo ${image.name}',
              excludeSemantics: true,
              child: PlancheTappable(
                onTap: () => _preview(context, image, load),
                minWidth: 0,
                minHeight: 0,
                focusRadius: 8,
                builder: (context, pressed) => Container(
                  width: single ? 210 : 103,
                  height: single ? 132 : 96,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: PlancheColors.accentTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    PlancheIcons.photo,
                    size: 28,
                    color: PlancheColors.accent,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class const _FileLine({
  required final ThreadAttachment file,
  required final Future<Uint8List> Function(ThreadAttachment) load,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Pièce jointe ${file.name}. Voir l’aperçu',
      excludeSemantics: true,
      child: PlancheTappable(
        onTap: () => _preview(context, file, load),
        minWidth: 0,
        minHeight: 0,
        focusRadius: 8,
        builder: (context, pressed) => Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0x0F000000),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Icon(PlancheIcons.paperclip, size: 18, color: color),
              Flexible(
                child: Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlancheText.t1.copyWith(color: color, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
