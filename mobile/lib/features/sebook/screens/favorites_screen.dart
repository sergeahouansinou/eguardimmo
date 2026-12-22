import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/widgets/session_gate.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import '../viewmodels/favorites_list_viewmodel.dart';
import '../widgets/detail/detail_top_bar.dart';
import '../widgets/favorites/favorite_row.dart';
import '../widgets/favorites/favorites_banner.dart';
import '../widgets/home/home_style.dart';
import '../widgets/home/home_toast.dart';
import '../widgets/public/public_controls.dart';
import '../widgets/public/public_register.dart';
import '../widgets/public/public_segments.dart';
import '../widgets/public/public_style.dart';

/// Écran 29 : biens sauvegardés du compte, filtrés par durée, avec retrait
/// annulable pendant cinq secondes.
class const FavoritesScreen({super.key}) extends StatelessWidget {
  static const undoDelay = Duration(seconds: 5);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DetailHeader(
              title: 'Mes favoris',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SessionGate(
                signedOutMessage: 'Connectez-vous pour retrouver les biens que vous avez sauvegardés.',
                builder: (context, user) => const _Content(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Content() extends StatefulWidget {
  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState() extends State<_Content> {
  static const _kinds = [null, ListingKind.longTerm, ListingKind.shortStay];
  static const _labels = ['Tous', 'Longue durée', 'Courte durée'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final viewModel = context.read<FavoritesListViewModel>();
      if (viewModel.state.dataOrNull == null) viewModel.load();
    });
  }

  Future<void> _remove(
    FavoritesListViewModel viewModel,
    ListingSummary listing,
  ) async {
    showHomeToast(
      context,
      'Retiré des favoris',
      duration: FavoritesScreen.undoDelay,
      actionLabel: 'Annuler',
      onAction: () => _restore(viewModel),
    );
    final failure = await viewModel.remove(listing);
    if (failure == null || !mounted) return;
    showHomeToast(context, failure, warning: true);
  }

  Future<void> _restore(FavoritesListViewModel viewModel) async {
    final failure = await viewModel.restore();
    if (failure == null || !mounted) return;
    showHomeToast(context, failure, warning: true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<FavoritesListViewModel>();
    return AsyncBody<List<ListingSummary>>(
      state: viewModel.state,
      onRetry: viewModel.load,
      skeleton: SkeletonKind.list,
      builder: (context, all) {
        final shown = viewModel.visible;
        final kindIndex = _kinds.indexOf(viewModel.kind);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FavoritesBanner(count: all.length),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: PublicSegments(
                label: 'Type d’annonce',
                labels: _labels,
                selected: kindIndex,
                onSelected: (index) => viewModel.selectKind(_kinds[index]),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: viewModel.load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    PublicLayout.gutter,
                    10,
                    PublicLayout.gutter,
                    24,
                  ),
                  children: [
                    if (shown.isEmpty)
                      _Empty(
                        everything: all.isEmpty,
                        onExplore: () => RouterManager.go(
                          Navigator.of(context),
                          RouteName.map,
                        ),
                      )
                    else
                      PublicRegister(
                        children: [
                          for (final listing in shown)
                            FavoriteRow(
                              key: ValueKey(listing.ref),
                              listing: listing,
                              onRemove: () => _remove(viewModel, listing),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class const _Empty({
  required final bool everything,
  required final VoidCallback onExplore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return everything
        ? PublicEmpty(
            icon: PublicIcons.emptyFavorites,
            title: 'Aucun favori pour le moment',
            message: 'Découvrez des biens qui vous ressemblent et ajoutez-les à vos favoris d’un simple tap sur le cœur.',
            actionLabel: 'Explorer les annonces',
            onAction: onExplore,
          )
        : const PublicEmpty(
            icon: PublicIcons.emptyCategory,
            title: 'Aucun favori dans cette catégorie',
            message: 'Changez de type d’annonce pour voir les autres biens.',
          );
  }
}
