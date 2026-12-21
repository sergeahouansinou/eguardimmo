import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/async_sliver_body.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/skeleton.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import '../viewmodels/explore_viewmodel.dart';
import '../widgets/home/home_header.dart';
import '../widgets/home/home_listing_post.dart';
import '../widgets/home/home_listing_row.dart';
import '../widgets/home/home_segments.dart';
import '../widgets/home/home_select.dart';
import '../widgets/home/home_style.dart';

/// Onglet Annonces : toutes les annonces publiées, filtrables par catégorie
/// et par durée, en liste compacte ou en grandes cartes. Les filtres sont
/// ceux de l'accueil.
class const ListingsScreen({super.key}) extends StatefulWidget {
  @override
  State<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState() extends State<ListingsScreen> {
  bool _asList = true;

  @override
  Widget build(BuildContext context) {
    final explore = context.watch<ExploreViewModel>();
    final filters = explore.filters;
    final page = explore.state.dataOrNull;
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeHeader(subtitle: 'Toutes les annonces'),
            Expanded(
              child: RefreshIndicator(
                onRefresh: explore.load,
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        HomeLayout.contentGutter,
                        0,
                        HomeLayout.contentGutter,
                        8,
                      ),
                      sliver: SliverList.list(
                        children: [
                          _TitleRow(
                            page: page,
                            category: filters.category,
                            onCategory: explore.selectCategory,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            spacing: 8,
                            children: [
                              Expanded(
                                child: Row(
                                  spacing: 8,
                                  children: [
                                    Flexible(
                                      flex: 3,
                                      child: HomeSegments<ListingKind>(
                                        label: 'Durée',
                                        compact: true,
                                        options: const [
                                          (
                                            ListingKind.longTerm,
                                            'Longue durée',
                                          ),
                                          (ListingKind.shortStay, 'Nuitée'),
                                        ],
                                        selected: filters.kind,
                                        onSelected: (kind) =>
                                            explore.applyFilters(
                                              filters.copyWith(kind: kind),
                                            ),
                                      ),
                                    ),
                                    Flexible(
                                      flex: 2,
                                      child: _Count(page: page),
                                    ),
                                  ],
                                ),
                              ),
                              HomeSegments<bool>(
                                label: 'Affichage',
                                compact: true,
                                options: const [
                                  (true, 'Liste'),
                                  (false, 'Cartes'),
                                ],
                                icons: const {
                                  true: HomeIcons.list,
                                  false: HomeIcons.cards,
                                },
                                selected: _asList,
                                allowClear: false,
                                onSelected: (value) =>
                                    setState(() => _asList = value ?? true),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 4)),
                    AsyncSliverBody<ListingPage>(
                      skeleton: SkeletonKind.list,
                      state: explore.state,
                      onRetry: explore.load,
                      emptyTitle: 'Aucune annonce',
                      emptyMessage: 'Essayez un autre type de bien.',
                      isEmpty: (page) => page.items.isEmpty,
                      builder: (context, page) =>
                          _Feed(page: page, asList: _asList, explore: explore),
                    ),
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

class const _TitleRow({
  required final ListingPage? page,
  required final ListingCategory? category,
  required final ValueChanged<ListingCategory?> onCategory,
}) extends StatelessWidget {
  static final _labels = [
    'Tous',
    for (final category in ListingCategory.values) category.singular,
  ];

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
      color: HomeColors.text,
    );
    final shown = page?.items.length;
    final count = page == null ? null : '$shown${page!.hasMore ? '+' : ''}';
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    if (count != null)
                      TextSpan(
                        text: count,
                        style: base.copyWith(color: HomeColors.accentDark),
                      ),
                    TextSpan(
                      text: count == null
                          ? 'Annonces vivantes'
                          : ' ${shown! > 1 ? 'annonces vivantes' : 'annonce vivante'}',
                    ),
                  ],
                ),
                maxLines: 1,
                style: base,
              ),
            ),
          ),
        ),
        HomeSelect(
          label: 'Type de bien',
          options: _labels,
          selected: switch (category) {
            null => 0,
            final ListingCategory value =>
              ListingCategory.values.indexOf(value) + 1,
          },
          onSelected: (index) =>
              onCategory(index == 0 ? null : ListingCategory.values[index - 1]),
        ),
      ],
    );
  }
}

class const _Count({required final ListingPage? page}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shown = page?.items.length;
    final text = shown == null
        ? ''
        : '$shown${page!.hasMore ? '+' : ''} ${shown > 1 ? 'affichées' : 'affichée'}';
    return Semantics(
      liveRegion: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          maxLines: 1,
          style: const TextStyle(
            fontSize: 12,
            height: 16 / 12,
            color: HomeColors.muted,
          ),
        ),
      ),
    );
  }
}

class const _Feed({
  required final ListingPage page,
  required final bool asList,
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
            final listing = page.items[index];
            return asList
                ? HomeListingRow(listing: listing)
                : HomeListingPost(listing: listing);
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
