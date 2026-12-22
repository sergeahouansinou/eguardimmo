import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../models/listing_video.dart';
import 'video_style.dart';

const _shadow = [
  Shadow(color: VideoColors.shade, blurRadius: 3, offset: Offset(0, 1)),
];

/// Bloc d'information en bas à gauche : agence, titre, ville et prix, légende
/// repliable, mots-clics et lien vers l'annonce.
class const VideoInfo({
  super.key,
  required final ListingVideo video,
  required final bool expanded,
  required final VoidCallback onToggleCaption,
  required final VoidCallback onOpenListing,
}) extends StatelessWidget {
  static const _collapsedLines = 2;
  static const _captionStyle = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    color: VideoColors.white92,
    shadows: _shadow,
  );

  bool _overflows(BuildContext context, double width) {
    final painter = TextPainter(
      text: TextSpan(text: video.caption, style: _captionStyle),
      maxLines: _collapsedLines,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final overflows = painter.didExceedMaxLines;
    painter.dispose();
    return overflows;
  }

  @override
  Widget build(BuildContext context) {
    final city = video.listing.city;
    final price =
        '${Formatters.moneyCompact(video.listing.price.minor, currency: video.listing.price.currency)}'
        '${video.listing.priceUnit.short}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Text(
          video.agency.name,
          style: const TextStyle(
            fontSize: 15,
            height: 20 / 15,
            fontWeight: FontWeight.w700,
            color: VideoColors.white,
            shadows: _shadow,
          ),
        ),
        Text(
          video.listing.title,
          style: const TextStyle(
            fontSize: 14,
            height: 20 / 14,
            fontWeight: FontWeight.w600,
            color: VideoColors.white,
            shadows: _shadow,
          ),
        ),
        Row(
          spacing: 6,
          children: [
            if (city != null) ...[
              const Icon(
                VideoIcons.pin,
                size: 14,
                color: VideoColors.white70,
                shadows: _shadow,
              ),
              Flexible(
                child: Text(
                  city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 20 / 13,
                    color: VideoColors.white70,
                    shadows: _shadow,
                  ),
                ),
              ),
            ],
            Flexible(
              child: Text(
                price,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  fontWeight: FontWeight.w700,
                  color: VideoColors.white,
                  shadows: _shadow,
                ),
              ),
            ),
          ],
        ),
        if (video.caption.isNotEmpty)
          LayoutBuilder(
            builder: (context, box) {
              final foldable = _overflows(context, box.maxWidth);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    video.caption,
                    maxLines: expanded ? null : _collapsedLines,
                    overflow: expanded ? null : TextOverflow.ellipsis,
                    style: _captionStyle,
                  ),
                  if (foldable || expanded)
                    InkWell(
                      onTap: onToggleCaption,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 20),
                        child: Align(
                          widthFactor: 1,
                          child: Text(
                            expanded ? 'voir moins' : 'voir plus',
                            style: const TextStyle(
                              fontSize: 11,
                              height: 14 / 11,
                              color: VideoColors.white70,
                              shadows: _shadow,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        if (video.tags.isNotEmpty)
          Text(
            video.tags.join(' '),
            style: const TextStyle(
              fontSize: 13,
              height: 20 / 13,
              color: VideoColors.tags,
              shadows: _shadow,
            ),
          ),
        Semantics(
          link: true,
          excludeSemantics: true,
          label: 'Voir l’annonce',
          child: Material(
            color: VideoColors.white20,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onOpenListing,
              child: const SizedBox(
                height: 32,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Icon(
                        VideoIcons.listing,
                        size: 14,
                        color: VideoColors.white,
                      ),
                      Flexible(
                        child: Text(
                          'Voir l’annonce',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 20 / 12,
                            fontWeight: FontWeight.w600,
                            color: VideoColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
