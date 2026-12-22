import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../models/video_comment.dart';
import 'video_style.dart';

class const VideoCommentTile({
  super.key,
  required final VideoComment comment,
  required final VoidCallback onReply,
  required final VoidCallback onDelete,
}) extends StatelessWidget {
  String _date(DateTime now) {
    final gap = now.difference(comment.createdAt);
    if (!gap.isNegative && gap < const Duration(minutes: 1)) {
      return 'À l’instant';
    }
    return Formatters.dateLong(comment.createdAt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final now = context.read<AppClock>().now();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        _Avatar(comment.initials),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: comment.authorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: VideoColors.white,
                      ),
                    ),
                    TextSpan(text: ' · ${_date(now)}'),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  color: VideoColors.white62,
                ),
              ),
              Text(
                comment.text,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  color: VideoColors.white,
                ),
              ),
              Row(
                spacing: 14,
                children: [
                  _TextAction(label: 'Répondre', onTap: onReply),
                  if (comment.mine)
                    _TextAction(
                      label: 'Supprimer',
                      color: VideoColors.destructive,
                      onTap: onDelete,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _Avatar(final String initials) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VideoColors.commentAvatar,
          shape: BoxShape.circle,
          border: Border.all(color: VideoColors.commentAvatarRing, width: 1.5),
        ),
        child: SizedBox.square(
          dimension: 32,
          child: Center(
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 12,
                height: 1,
                fontWeight: FontWeight.w600,
                color: VideoColors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _TextAction({
  required final String label,
  required final VoidCallback onTap,
  final Color color = VideoColors.white62,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 28),
        child: Align(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(fontSize: 11, height: 14 / 11, color: color),
          ),
        ),
      ),
    );
  }
}
