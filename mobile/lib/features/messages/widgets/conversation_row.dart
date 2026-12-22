import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/thread.dart';

/// Ligne `.cv` de la boîte : avatar de 48 px, nom et heure, objet, aperçu
/// avec trombone et point « non lu », puis le bouton d'actions.
class const ConversationRow({
  super.key,
  required final ThreadSummary thread,
  required final String name,
  required final DateTime now,
  required final VoidCallback onOpen,
  required final VoidCallback onActions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unread = thread.unread;
    final when = Formatters.shortDateTime(thread.lastMessageAt, now: now);
    final nameStyle = PlancheText.rowTitle.copyWith(
      fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
    );
    final preview = PlancheText.t2.copyWith(
      fontSize: 12,
      color: unread ? PlancheColors.text : PlancheColors.muted,
      fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: PlancheTappable(
            onTap: onOpen,
            fill: true,
            minWidth: 0,
            minHeight: 72,
            focusRadius: 0,
            semanticLabel:
                '${unread ? 'Non lue. ' : ''}$name. ${thread.subject}. '
                '${thread.preview}. $when',
            builder: (context, pressed) => ColoredBox(
              color: pressed ? PlancheColors.pressed : Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
                child: Row(
                  spacing: 10,
                  children: [
                    ExcludeSemantics(
                      child: PlancheAvatar(
                        initials: PlancheAvatar.initialsOf(name),
                        size: PlancheAvatarSize.conversation,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            spacing: 8,
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: nameStyle,
                                ),
                              ),
                              Text(when, style: PlancheText.t3),
                            ],
                          ),
                          Text(
                            thread.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PlancheText.t2.copyWith(
                              color: PlancheColors.text2,
                            ),
                          ),
                          Row(
                            spacing: 6,
                            children: [
                              Expanded(
                                child: Text(
                                  thread.preview,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: preview,
                                ),
                              ),
                              if (thread.hasAttachments)
                                const Icon(
                                  PlancheIcons.paperclip,
                                  size: 13,
                                  color: PlancheColors.muted,
                                ),
                              if (unread)
                                Semantics(
                                  label: 'Non lue',
                                  child: SizedBox(
                                    width: 8,
                                    height: 8,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: PlancheColors.accent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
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
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: PlancheIconButton(
            icon: PlancheIcons.of(0xf8da),
            label: 'Actions pour $name',
            onPressed: onActions,
          ),
        ),
      ],
    );
  }
}
