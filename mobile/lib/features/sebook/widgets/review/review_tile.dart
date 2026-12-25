import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../models/review.dart';
import '../detail/detail_style.dart';
import '../home/home_style.dart';
import 'review_stars.dart';

/// Un avis : initiales, auteur, date, note, texte et mentions.
class const ReviewTile({super.key, required final ListingReview review})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final comment = review.comment;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          ExcludeSemantics(child: ReviewAvatar(initials: review.initials)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      review.authorName,
                      style: TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.text,
                      ),
                    ),
                    Text(
                      Formatters.dateLong(review.createdAt.toLocal()),
                      style: TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        color: HomeColors.muted,
                      ),
                    ),
                  ],
                ),
                ReviewStars(rating: review.rating.toDouble()),
                if (comment != null && comment.isNotEmpty)
                  Text(
                    comment,
                    style: TextStyle(
                      fontSize: 13,
                      height: 19 / 13,
                      color: HomeColors.text2,
                    ),
                  ),
                if (review.verifiedStay || review.awaitingModeration)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (review.verifiedStay)
                          ReviewBadge(
                            label: 'Séjour vérifié',
                            icon: ReviewIcons.verified,
                            background: DetailColors.okTint,
                            foreground: DetailColors.okText,
                          ),
                        if (review.awaitingModeration)
                          ReviewBadge(
                            label: 'En attente de modération',
                            background: DetailColors.neutralTint,
                            foreground: DetailColors.neutralText,
                          ),
                      ],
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

class const ReviewAvatar({super.key, required final String initials})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HomeColors.card,
        shape: BoxShape.circle,
        border: Border.all(
          color: EgBrightness.pick(
            const Color(0xFFBFD8DF),
            EgTokens.darkBorderToggle,
          ),
          width: 1.5,
        ),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: HomeColors.accentDark,
        ),
      ),
    );
  }
}

class const ReviewBadge({
  super.key,
  required final String label,
  required final Color background,
  required final Color foreground,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            if (icon != null) Icon(icon, size: 12, color: foreground),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
