import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../auth/widgets/require_sign_in.dart';
import '../../models/listing.dart';
import '../../models/listing_enums.dart';
import '../../models/listing_requests.dart';
import '../../viewmodels/favorites_viewmodel.dart';
import '../favorite_button.dart';
import '../review/report_sheet.dart';
import '../visit_sheet.dart';
import 'home_sheet.dart';
import 'home_style.dart';
import 'listing_link.dart';

Future<void> showListingActionsSheet(
  BuildContext context,
  ListingSummary listing, {
  bool showDetails = true,
}) => showHomeSheet<void>(
  context,
  builder: (_) => ListingActionsSheet(
    listing: listing,
    parent: context,
    showDetails: showDetails,
  ),
);

/// Actions d'une annonce du fil : fiche, visite, favori, partage.
class const ListingActionsSheet({
  super.key,
  required final ListingSummary listing,
  required final BuildContext parent,
  final bool showDetails = true,
}) extends StatelessWidget {
  void _close(BuildContext context) => Navigator.of(context).pop();

  Future<void> _details(BuildContext context) async {
    _close(context);
    await Navigator.pushNamed<Object?>(
      parent,
      RouteName.listing,
      arguments: ListingArgs(listing.ref),
    );
  }

  Future<void> _visit(BuildContext context) async {
    _close(context);
    if (!await requireSignIn(parent) || !parent.mounted) return;
    await showVisitSheet(parent, listingRef: listing.ref);
  }

  Future<void> _favorite(BuildContext context) async {
    _close(context);
    await toggleListingFavorite(parent, listing.ref);
  }

  Future<void> _reviews(BuildContext context, {required bool compose}) async {
    _close(context);
    await Navigator.pushNamed<Object?>(
      parent,
      RouteName.listingReviews,
      arguments: ItemArgs(
        ListingReviewsRequest(
          ref: listing.ref,
          title: listing.title,
          compose: compose,
        ),
      ),
    );
  }

  Future<void> _report(BuildContext context) async {
    _close(context);
    if (!await requireSignIn(parent) || !parent.mounted) return;
    await showReportSheet(parent, listingRef: listing.ref);
  }

  Future<void> _share(BuildContext context) async {
    _close(context);
    await copyListingLink(parent, listing);
  }

  @override
  Widget build(BuildContext context) {
    final favorite = context.select<FavoritesViewModel, bool>(
      (favorites) => favorites.isFavorite(listing.ref),
    );
    final host = listing.hostName ?? 'l’annonceur';
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    listing.title,
                    style: TextStyle(
                      fontSize: 15,
                      height: 20 / 15,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.text,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _Badge(
                      listing.kind == ListingKind.longTerm
                          ? 'Longue durée'
                          : 'Courte durée',
                    ),
                    _Badge(listing.category.singular),
                  ],
                ),
              ],
            ),
          ),
          if (showDetails)
            _ActionRow(
              icon: HomeIcons.detailsSheet,
              color: HomeColors.accentDark,
              title: 'Voir les détails',
              subtitle: 'Consulter la fiche complète',
              chevron: true,
              onTap: () => unawaited(_details(context)),
            ),
          _ActionRow(
            icon: HomeIcons.visit,
            color: HomeColors.accent,
            title: 'Demander une visite',
            subtitle: 'Proposer un créneau à $host',
            chevron: true,
            onTap: () => unawaited(_visit(context)),
          ),
          _ActionRow(
            icon: favorite ? HomeIcons.heartFilled : HomeIcons.heart,
            color: HomeColors.error,
            title: favorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
            subtitle: 'Retrouvez-le dans vos favoris',
            onTap: () => unawaited(_favorite(context)),
          ),
          _ActionRow(
            icon: HomeIcons.reviews,
            color: HomeColors.accentDark,
            title: 'Voir les avis',
            subtitle: 'Consulter les avis des voyageurs',
            chevron: true,
            onTap: () => unawaited(_reviews(context, compose: false)),
          ),
          _ActionRow(
            icon: HomeIcons.review,
            color: HomeColors.accentDark,
            title: 'Donner mon avis',
            subtitle: 'Partager votre expérience',
            chevron: true,
            onTap: () => unawaited(_reviews(context, compose: true)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SizedBox(
              height: 1,
              child: ColoredBox(
                color: EgBrightness.pick(
                  const Color(0xFFDDE4E5),
                  EgTokens.darkBorderDefault,
                ),
              ),
            ),
          ),
          _ActionRow(
            icon: HomeIcons.share,
            color: HomeColors.accentDark,
            title: 'Partager l’annonce',
            subtitle: 'Faire découvrir cette opportunité',
            onTap: () => unawaited(_share(context)),
          ),
          _ActionRow(
            icon: HomeIcons.report,
            color: HomeColors.error,
            title: 'Signaler l’annonce',
            subtitle: 'Contenu inapproprié ou frauduleux',
            chevron: true,
            titleColor: HomeColors.error,
            onTap: () => unawaited(_report(context)),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _close(context),
            child: SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  spacing: 12,
                  children: [
                    Icon(HomeIcons.close, size: 20, color: HomeColors.muted),
                    Text(
                      'Fermer',
                      style: TextStyle(fontSize: 15, color: HomeColors.text2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _ActionRow({
  required final IconData icon,
  required final Color color,
  required final String title,
  required final String subtitle,
  required final VoidCallback onTap,
  final bool chevron = false,
  Color? titleColor,
}) extends StatelessWidget {
  final Color? _titleColor = titleColor;
  Color get titleColor => _titleColor ?? HomeColors.text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              spacing: 12,
              children: [
                SizedBox.square(
                  dimension: 36,
                  child: Icon(icon, size: 18, color: color),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          height: 16 / 12,
                          color: HomeColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (chevron)
                  Icon(HomeIcons.chevron, size: 20, color: HomeColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Badge(final String label) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: EgBrightness.pick(
          const Color(0xFFECFDF3),
          EgTokens.darkSuccessBg,
        ),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            height: 16 / 11,
            fontWeight: FontWeight.w600,
            color: EgBrightness.pick(
              const Color(0xFF067647),
              EgTokens.darkSuccessBorder,
            ),
          ),
        ),
      ),
    );
  }
}
