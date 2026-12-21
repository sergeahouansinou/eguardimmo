import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/listing.dart';
import '../../viewmodels/favorites_viewmodel.dart';
import '../favorite_button.dart';
import '../home/home_style.dart';
import '../home/listing_actions_sheet.dart';
import '../home/post_action.dart';
import 'detail_style.dart';

/// Barre de la fiche : retour, titre centré, favori et actions.
class const DetailTopBar({
  super.key,
  required final ListingSummary? listing,
  required final VoidCallback onBack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = listing;
    return DetailHeader(
      title: 'Détails',
      onBack: onBack,
      actions: summary == null
          ? const [SizedBox(width: 88)]
          : [
              _Heart(listing: summary),
              PostAction(
                icon: HomeIcons.more,
                label: 'Plus d’options',
                semanticLabel: 'Plus d’options',
                color: HomeColors.accent,
                onTap: () => showListingActionsSheet(
                  context,
                  summary,
                  showDetails: false,
                ),
              ),
            ],
    );
  }
}

/// Barre fine des écrans de la fiche : retour, titre centré, actions à droite.
class const DetailHeader({
  super.key,
  required final String title,
  required final VoidCallback onBack,
  final List<Widget> actions = const [SizedBox(width: 44)],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: HomeColors.background,
        border: Border(
          bottom: BorderSide(color: DetailColors.topLine, width: .5),
        ),
      ),
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            const SizedBox(width: 4),
            PostAction(
              icon: DetailIcons.back,
              label: 'Retour',
              semanticLabel: 'Retour',
              color: HomeColors.accent,
              onTap: onBack,
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 24 / 16,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
              ),
            ),
            ...actions,
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

class const _Heart({required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final favorite = context.select<FavoritesViewModel, bool>(
      (favorites) => favorites.isFavorite(listing.ref),
    );
    return PostAction(
      icon: favorite ? HomeIcons.heartFilled : HomeIcons.heart,
      label: favorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
      semanticLabel: favorite
          ? 'Retirer des favoris : ${listing.title}'
          : 'Ajouter aux favoris : ${listing.title}',
      selected: favorite,
      color: favorite ? HomeColors.error : HomeColors.accent,
      onTap: () => toggleListingFavorite(context, listing.ref),
    );
  }
}
