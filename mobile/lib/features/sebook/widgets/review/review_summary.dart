import 'package:flutter/material.dart';

import '../../models/review.dart';
import '../home/home_style.dart';
import 'review_stars.dart';

String reviewAverage(double average) =>
    average.toStringAsFixed(1).replaceAll('.', ',');

String reviewCount(int count) => '$count avis';

/// Note moyenne et répartition des notes de l'annonce.
class const ReviewSummaryCard({
  super.key,
  required final String listingTitle,
  required final ReviewSummary summary,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final average = summary.average;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Text(
          listingTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            height: 20 / 14,
            color: HomeColors.text2,
          ),
        ),
        Row(
          spacing: 16,
          children: [
            Semantics(
              container: true,
              label: average == null
                  ? 'Aucune note'
                  : 'Note moyenne ${reviewAverage(average)} sur 5, '
                        '${reviewCount(summary.count)}',
              excludeSemantics: true,
              child: SizedBox(
                width: 84,
                child: Column(
                  children: [
                    Text(
                      average == null ? '—' : reviewAverage(average),
                      style: const TextStyle(
                        fontSize: 34,
                        height: 40 / 34,
                        fontWeight: FontWeight.w700,
                        color: HomeColors.text,
                      ),
                    ),
                    if (average != null) ReviewStars(rating: average),
                    Text(
                      reviewCount(summary.count),
                      style: const TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        color: HomeColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                spacing: 5,
                children: [
                  for (final stars in const [5, 4, 3, 2, 1])
                    _DistributionRow(
                      stars: stars,
                      share: summary.share(stars),
                      count: summary.countOf(stars),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class const _DistributionRow({
  required final int stars,
  required final double share,
  required final int count,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 11,
      height: 14 / 11,
      color: HomeColors.muted,
    );
    return Semantics(
      label: '$stars étoiles : $count',
      excludeSemantics: true,
      child: Row(
        spacing: 8,
        children: [
          SizedBox(width: 14, child: Text('$stars', style: style)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: share,
                minHeight: 4,
                backgroundColor: HomeColors.accentTint,
                color: HomeColors.accent,
              ),
            ),
          ),
          SizedBox(
            width: 18,
            child: Text('$count', textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }
}
