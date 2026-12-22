import 'package:flutter/material.dart';

import '../../models/listing_video.dart';
import 'video_style.dart';

/// Colonne d'actions à droite : avatar de l'agence, j'aime, commentaires,
/// enregistrer, partager et menu « plus ».
class const VideoActions({
  super.key,
  required final ListingVideo video,
  required final VoidCallback onAgency,
  required final VoidCallback onLike,
  required final VoidCallback onComments,
  required final VoidCallback onSave,
  required final VoidCallback onShare,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: VideoLayout.actionsWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          _AgencyAvatar(
            agency: video.agency,
            onTap: video.agency.ref == null ? null : onAgency,
          ),
          _Action(
            icon: video.liked ? VideoIcons.liked : VideoIcons.like,
            color: video.liked ? VideoColors.destructive : VideoColors.white,
            label: 'J’aime',
            count: video.likes,
            selected: video.liked,
            onTap: onLike,
          ),
          _Action(
            icon: VideoIcons.comments,
            label: 'Commentaires',
            count: video.comments,
            onTap: onComments,
          ),
          _Action(
            icon: video.saved ? VideoIcons.saved : VideoIcons.save,
            color: video.saved ? VideoColors.accent : VideoColors.white,
            label: 'Enregistrer',
            count: video.saves,
            selected: video.saved,
            onTap: onSave,
          ),
          _Action(
            icon: VideoIcons.share,
            label: 'Partager',
            count: video.shares,
            onTap: onShare,
          ),
          _Action(
            icon: VideoIcons.more,
            size: 26,
            label: 'Plus d’options',
            onTap: onMore,
          ),
        ],
      ),
    );
  }
}

class const _Action({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final Color color = VideoColors.white,
  final double size = 30,
  final int? count,
  final bool? selected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shown = count;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        toggled: selected,
        label: label,
        value: shown == null ? null : '$shown',
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 30,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: VideoLayout.actionsWidth,
              minHeight: 48,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                Icon(
                  icon,
                  size: size,
                  color: color,
                  shadows: const [
                    Shadow(
                      color: VideoColors.shade,
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                if (shown != null)
                  SizedBox(
                    width: VideoLayout.actionsWidth,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$shown',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 20 / 12,
                          fontWeight: FontWeight.w700,
                          color: VideoColors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _AgencyAvatar({
  required final VideoAgency agency,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = 'Voir l’agence ${agency.name}';
    return Tooltip(
      message: label,
      child: Semantics(
        button: onTap != null,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 30,
          child: SizedBox(
            width: VideoLayout.actionsWidth,
            height: 48,
            child: Center(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: VideoColors.agencyAvatar,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: Text(
                      agency.initial,
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: VideoColors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
