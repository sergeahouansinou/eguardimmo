import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/app_button.dart';
import '../../models/listing_requests.dart';
import '../../models/review.dart';
import '../../services/marketplace_service.dart';
import '../../viewmodels/reviews_viewmodel.dart';
import '../detail/detail_sections.dart';
import '../detail/detail_style.dart';
import '../home/home_style.dart';
import 'review_summary.dart';
import 'review_tile.dart';

/// Aperçu des avis dans la fiche : note moyenne, deux avis, accès à la liste.
class const DetailReviews({
  super.key,
  required final String listingRef,
  required final String listingTitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      key: ValueKey(listingRef),
      create: (context) => ReviewsViewModel(
        context.read<MarketplaceService>(),
        listingRef,
        perPage: 2,
      )..load(),
      child: _Preview(listingRef: listingRef, listingTitle: listingTitle),
    );
  }
}

class const _Preview({
  required final String listingRef,
  required final String listingTitle,
}) extends StatelessWidget {
  void _openAll(BuildContext context) => Navigator.pushNamed<Object?>(
    context,
    RouteName.listingReviews,
    arguments: ItemArgs(
      ListingReviewsRequest(ref: listingRef, title: listingTitle),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReviewsViewModel>();
    final page = viewModel.state.dataOrNull;
    final summary = page?.summary;
    final average = summary?.average;
    return DetailSection(
      title: 'Avis clients',
      children: [
        switch ((page, viewModel.state)) {
          (final ReviewsPage page, _) => _Loaded(
            page: page,
            average: average,
            onAll: () => _openAll(context),
          ),
          (_, Failed<ReviewsPage>(:final message)) => _Failure(
            message: message,
            onRetry: viewModel.load,
          ),
          _ => const SizedBox(
            height: 48,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        },
      ],
    );
  }
}

class const _Loaded({
  required final ReviewsPage page,
  required final double? average,
  required final VoidCallback onAll,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = page.summary.count;
    final shown = average;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (shown != null)
          Semantics(
            container: true,
            label:
                'Note moyenne ${reviewAverage(shown)} sur 5, '
                '${reviewCount(count)}',
            excludeSemantics: true,
            child: Row(
              spacing: 4,
              children: [
                const Icon(
                  ReviewIcons.star,
                  size: 16,
                  color: HomeColors.accent,
                ),
                Text(
                  reviewAverage(shown),
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
                Text(
                  '($count)',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    color: HomeColors.text2,
                  ),
                ),
              ],
            ),
          )
        else
          const Text(
            'Aucun avis pour le moment.',
            style: TextStyle(
              fontSize: 14,
              height: 20 / 14,
              color: HomeColors.text2,
            ),
          ),
        if (page.items.isNotEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              color: HomeColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: DetailColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Column(
                children: [
                  for (final (index, review) in page.items.indexed) ...[
                    if (index > 0)
                      const Divider(height: 1, color: HomeColors.line),
                    ReviewTile(review: review),
                  ],
                ],
              ),
            ),
          ),
        AppButton(
          label: count == 0 ? 'Laisser un avis' : 'Voir tous les avis',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: onAll,
        ),
      ],
    );
  }
}

class const _Failure({
  required final String message,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(message),
        AppButton(
          label: 'Réessayer',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
