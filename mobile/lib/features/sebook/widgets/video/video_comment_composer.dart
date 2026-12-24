import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'video_style.dart';

/// Bandeau « Réponse à … » annulable puis champ « Ajouter un commentaire… »
/// et bouton d'envoi, grisé tant que le champ est vide.
class const VideoCommentComposer({
  super.key,
  required final TextEditingController controller,
  required final FocusNode focus,
  required final String? replyTo,
  required final int limit,
  required final bool sending,
  required final VoidCallback onCancelReply,
  required final VoidCallback onSend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (replyTo != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Réponse à $replyTo',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      color: VideoColors.white62,
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Annuler la réponse',
                  child: Semantics(
                    button: true,
                    label: 'Annuler la réponse',
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: onCancelReply,
                      radius: 18,
                      child: const SizedBox.square(
                        dimension: 28,
                        child: Icon(
                          VideoIcons.close,
                          size: 16,
                          color: VideoColors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: Semantics(
                    label: 'Ajouter un commentaire',
                    child: TextField(
                      controller: controller,
                      focusNode: focus,
                      maxLines: 1,
                      textInputAction: TextInputAction.send,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(limit),
                      ],
                      onSubmitted: (_) => onSend(),
                      cursorColor: VideoColors.white,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        color: VideoColors.white,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Ajouter un commentaire…',
                        hintStyle: const TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: VideoColors.white50,
                        ),
                        filled: true,
                        fillColor: VideoColors.field,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  final enabled = controller.text.trim().isNotEmpty && !sending;
                  return Tooltip(
                    message: 'Envoyer',
                    child: Semantics(
                      button: true,
                      enabled: enabled,
                      label: 'Envoyer',
                      excludeSemantics: true,
                      child: Opacity(
                        opacity: enabled ? 1 : .4,
                        child: IgnorePointer(
                          ignoring: !enabled,
                          child: Material(
                            color: VideoColors.accent,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: onSend,
                              child: const SizedBox.square(
                                dimension: 44,
                                child: Icon(
                                  VideoIcons.send,
                                  size: 20,
                                  color: VideoColors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
