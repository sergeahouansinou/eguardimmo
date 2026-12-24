import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/state/load_state.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../auth/widgets/require_sign_in.dart';
import '../models/listing_requests.dart';
import '../models/review.dart';
import '../viewmodels/reviews_viewmodel.dart';
import '../widgets/detail/detail_style.dart';
import '../widgets/detail/detail_top_bar.dart';
import '../widgets/home/home_style.dart';
import '../widgets/review/review_filters.dart';
import '../widgets/review/review_sheet.dart';
import '../widgets/review/review_summary.dart';
import '../widgets/review/review_tile.dart';

class const ReviewsScreen({
  super.key,
  required final ListingReviewsRequest request,
}) extends StatefulWidget {
  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState() extends State<ReviewsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final viewModel = context.read<ReviewsViewModel>();
      if (widget.request.agency) return;
      if (widget.request.compose) {
        unawaited(_write(viewModel));
      } else if (context.read<SessionViewModel>().isSignedIn) {
        unawaited(viewModel.loadMine());
      }
    });
  }

  Future<void> _write(ReviewsViewModel viewModel) async {
    if (!await requireSignIn(context) || !mounted) return;
    await viewModel.loadMine();
    if (viewModel.mine != null || !mounted) return;
    final review = await showReviewSheet(
      context,
      listingRef: widget.request.ref,
      listingTitle: widget.request.title,
    );
    if (review == null || !mounted) return;
    viewModel.submitted(review);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Avis envoyé avec succès')));
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReviewsViewModel>();
    final bottom = MediaQuery.paddingOf(context).bottom.clamp(12.0, 24.0);
    final sent = viewModel.mine != null;
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DetailHeader(
              title: 'Avis clients',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Stack(
                children: [
                  AsyncBody<ReviewsPage>(
                    state: viewModel.state,
                    onRetry: viewModel.load,
                    skeleton: SkeletonKind.list,
                    builder: (context, page) => _Content(
                      request: widget.request,
                      page: page,
                      viewModel: viewModel,
                    ),
                  ),
                  if (!widget.request.agency)
                    Positioned(
                      left: 26,
                      right: 26,
                      bottom: bottom,
                      child: AppButton(
                        label: sent ? 'Avis envoyé' : 'Laisser un avis',
                        expanded: true,
                        onPressed: sent ? null : () => _write(viewModel),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Content({
  required final ListingReviewsRequest request,
  required final ReviewsPage page,
  required final ReviewsViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mine = viewModel.mine;
    final pending = mine != null && mine.awaitingModeration ? mine : null;
    final empty = page.items.isEmpty && pending == null;
    return NotificationListener<ScrollNotification>(
      onNotification: (scroll) {
        if (scroll.metrics.extentAfter < 240) viewModel.loadMore();
        return false;
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          96 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (viewModel.state is Loading<ReviewsPage>)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          ReviewSummaryCard(listingTitle: request.title, summary: page.summary),
          const SizedBox(height: 12),
          ReviewFilters(
            summary: page.summary,
            filter: viewModel.filter,
            sort: viewModel.sort,
            onFilter: viewModel.select,
            onSort: viewModel.order,
          ),
          const SizedBox(height: 8),
          if (empty)
            _Empty(
              filtered: viewModel.filter != ReviewFilter.all,
              agency: request.agency,
            )
          else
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
                    for (final (index, review) in [
                      ?pending,
                      ...page.items,
                    ].indexed) ...[
                      if (index > 0)
                        const Divider(height: 1, color: HomeColors.line),
                      ReviewTile(review: review),
                    ],
                  ],
                ),
              ),
            ),
          _MoreFooter(viewModel: viewModel),
        ],
      ),
    );
  }
}

class const _MoreFooter({required final ReviewsViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (viewModel.loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final failure = viewModel.moreFailure;
    if (failure == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        spacing: 8,
        children: [
          Text(failure, textAlign: TextAlign.center),
          AppButton(
            label: 'Réessayer',
            style: AppButtonStyle.outline,
            onPressed: viewModel.loadMore,
          ),
        ],
      ),
    );
  }
}

class const _Empty({required final bool filtered, required final bool agency})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        spacing: 6,
        children: [
          const ExcludeSemantics(
            child: Icon(ReviewIcons.starEmpty, size: 32, color: HomeColors.pin),
          ),
          const Text(
            'Aucun avis pour le moment',
            style: TextStyle(
              fontSize: 15,
              height: 20 / 15,
              fontWeight: FontWeight.w600,
              color: HomeColors.text,
            ),
          ),
          Text(
            filtered
                ? 'Aucun avis ne correspond à ce filtre.'
                : agency
                ? 'Les annonces de cette agence n’ont pas encore d’avis.'
                : 'Soyez le premier à donner votre avis sur cette annonce.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              color: HomeColors.text2,
            ),
          ),
        ],
      ),
    );
  }
}
