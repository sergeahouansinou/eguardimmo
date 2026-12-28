import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/async_sliver_body.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/skeleton.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import '../models/place.dart';
import '../viewmodels/explore_viewmodel.dart';
import '../viewmodels/place_search_viewmodel.dart';
import '../widgets/home/active_filters_bar.dart';
import '../widgets/home/home_featured_carousel.dart';
import '../widgets/home/home_filter_button.dart';
import '../widgets/home/home_filters_sheet.dart';
import '../widgets/home/home_header.dart';
import '../widgets/home/home_listing_post.dart';
import '../widgets/home/home_search_field.dart';
import '../widgets/home/home_section_title.dart';
import '../widgets/home/home_select.dart';
import '../widgets/home/home_style.dart';
import '../widgets/place_suggestions.dart';

class const ExploreScreen({super.key}) extends StatefulWidget {
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState() extends State<ExploreScreen> {
  static const _featuredCount = 3;

  final _destination = TextEditingController();
  bool _searching = false;
  late final ExploreViewModel _explore = context.read<ExploreViewModel>();
  Place? _place;

  @override
  void initState() {
    super.initState();
    _place = _explore.filters.place;
    _destination.text = _place?.name ?? '';
    _explore.addListener(_syncDestination);
  }

  void _syncDestination() {
    final place = _explore.filters.place;
    if (place == _place) return;
    _place = place;
    if (!_searching) _destination.text = place?.name ?? '';
  }

  @override
  void dispose() {
    _explore.removeListener(_syncDestination);
    _destination.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    setState(() => _searching = text.trim().isNotEmpty);
    context.read<PlaceSearchViewModel>().onChanged(text);
  }

  void _pick(Place? place) {
    context.read<PlaceSearchViewModel>().clear();
    _destination.text = place?.name ?? '';
    setState(() => _searching = false);
    FocusScope.of(context).unfocus();
    unawaited(context.read<ExploreViewModel>().selectPlace(place));
  }

  void _clearFilters() {
    context.read<PlaceSearchViewModel>().clear();
    _destination.clear();
    setState(() => _searching = false);
    unawaited(context.read<ExploreViewModel>().clearFilters());
  }

  Future<void> _more(ExploreViewModel explore) async {
    final page = explore.state.dataOrNull;
    if (page == null) return;
    if (page.hasMore) {
      await explore.loadMore();
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Toutes les annonces sont affichées.')),
      );
  }

  Future<void> _openFilters(ExploreViewModel explore) async {
    final chosen = await showHomeFiltersSheet(
      context,
      initial: explore.filters,
    );
    if (chosen == null || !mounted) return;
    _destination.clear();
    setState(() => _searching = false);
    await explore.applyFilters(chosen);
  }

  void _submit() {
    final search = context.read<PlaceSearchViewModel>();
    if (search.status == PlaceSearchStatus.results &&
        search.places.isNotEmpty) {
      _pick(search.places.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final explore = context.watch<ExploreViewModel>();
    final search = context.watch<PlaceSearchViewModel>();
    final filters = explore.filters;
    final page = explore.state.dataOrNull;
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            HomeHeader(
              action: HomeFilterButton(
                count: filters.activeCount,
                onTap: () => _openFilters(explore),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                HomeLayout.headerGutter,
                6,
                HomeLayout.headerGutter,
                10,
              ),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: HomeSearchField(
                      controller: _destination,
                      onChanged: _onChanged,
                      onSubmitted: _submit,
                    ),
                  ),
                  HomeSelect(
                    label: 'Catégorie',
                    options: [
                      'Tous',
                      for (final category in ListingCategory.values)
                        category.singular,
                    ],
                    selected: switch (filters.category) {
                      null => 0,
                      final value => ListingCategory.values.indexOf(value) + 1,
                    },
                    onSelected: (index) => explore.selectCategory(
                      index == 0 ? null : ListingCategory.values[index - 1],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: explore.load,
                child: CustomScrollView(
                  slivers: [
                    if (_searching)
                      SliverToBoxAdapter(
                        child: PlaceSuggestions(
                          status: search.status,
                          places: search.places,
                          failure: search.failure,
                          onSelected: _pick,
                          onRetry: search.retry,
                        ),
                      )
                    else ...[
                      if (filters.activeCount > 0)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            HomeLayout.contentGutter,
                            0,
                            HomeLayout.contentGutter,
                            8,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: ActiveFiltersBar(
                              count: filters.activeCount,
                              onClear: _clearFilters,
                            ),
                          ),
                        ),
                      if (page != null && page.items.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            HomeLayout.contentGutter,
                            2,
                            HomeLayout.contentGutter,
                            8,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: HomeFeaturedCarousel(
                              listings: page.items
                                  .take(_featuredCount)
                                  .toList(growable: false),
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: HomeSectionTitle(
                          title: filters.activeCount == 0
                              ? 'Annonces récentes'
                              : 'Résultats',
                          loading: explore.state.isLoading && page != null,
                          onMore: page == null ? null : () => _more(explore),
                        ),
                      ),
                      AsyncSliverBody<ListingPage>(
                        skeleton: SkeletonKind.list,
                        state: explore.state,
                        onRetry: explore.load,
                        emptyTitle: 'Aucune annonce',
                        emptyMessage:
                            'Aucune annonce ne correspond à votre recherche.',
                        isEmpty: (page) => page.items.isEmpty,
                        builder: (context, page) =>
                            _FeedSliver(page: page, explore: explore),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _FeedSliver({
  required final ListingPage page,
  required final ExploreViewModel explore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final extra = (page.hasMore || page.moreFailure != null) ? 1 : 0;
    return SliverPadding(
      padding: EdgeInsets.only(
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
      ),
      sliver: SliverList.builder(
        itemCount: page.items.length + extra,
        itemBuilder: (context, index) {
          if (index < page.items.length) {
            return HomeListingPost(listing: page.items[index]);
          }
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: HomeLayout.contentGutter,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (page.moreFailure != null) ...[
                  InlineMessage(message: page.moreFailure!),
                  const SizedBox(height: 8),
                ],
                AppButton(
                  label: 'Afficher plus d’annonces',
                  style: AppButtonStyle.outline,
                  loading: page.loadingMore,
                  onPressed: explore.loadMore,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
