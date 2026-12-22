import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../ui/ag_icons.dart';
import '../../visits/listings/models/listing.dart';
import '../../visits/listings/models/listing_enums.dart';
import '../../visits/listings/models/listing_form_args.dart';
import '../../visits/listings/viewmodels/listing_viewmodel.dart';
import '../../visits/viewmodels/guarded_writes.dart';
import '../viewmodels/listing_actions_viewmodel.dart';
import 'lot_controls.dart';
import 'lot_icons.dart';
import 'lot_sheet.dart';
import 'lot_toast.dart';

const _missingLabels = {
  'title': 'titre',
  'price_minor': 'prix',
  'city_id': 'ville',
  'capacity': 'capacité d’accueil',
};

LotBadgeTone listingTone(ListingStatus status) => switch (status) {
  ListingStatus.draft => LotBadgeTone.warning,
  ListingStatus.published => LotBadgeTone.ok,
  ListingStatus.archived => LotBadgeTone.error,
};

/// Visibilité, capacité et actions d'une annonce chargée par son identifiant.
class const LotListingBlock({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ListingViewModel>();
    return AsyncBody<Listing>(
      state: viewModel.state,
      onRetry: viewModel.load,
      skeleton: SkeletonKind.compact,
      builder: (context, listing) => _Loaded(listing: listing),
    );
  }
}

class const _Loaded({required final Listing listing}) extends StatelessWidget {
  Future<void> _togglePublish(BuildContext context) async {
    final viewModel = context.read<ListingViewModel>();
    final published = listing.isPublished;
    if (!published && !listing.isComplete) {
      showLotToast(
        context,
        'Publication impossible : il manque ${_missing(listing)}',
        error: true,
      );
      return;
    }
    final result = published
        ? await viewModel.archive()
        : await viewModel.publish();
    if (!context.mounted) return;
    switch (result) {
      case Saved():
        showLotToast(
          context,
          published
              ? 'Annonce archivée : retirée de la recherche, les réservations en cours restent valables'
              : 'Annonce publiée',
        );
      case SaveRefused(:final message):
        showLotToast(context, message, error: true);
      case SaveIgnored():
        break;
    }
  }

  Future<void> _setCapacity(BuildContext context, int value) async {
    final result = await context.read<ListingCapacityViewModel>().setCapacity(
      value,
    );
    if (!context.mounted) return;
    if (result case SaveRefused(:final message)) {
      showLotToast(context, message, error: true);
    }
  }

  Future<void> _share(BuildContext context) async {
    if (!listing.isPublished) {
      showLotToast(
        context,
        'Publiez l’annonce pour obtenir un lien public',
        error: true,
      );
      return;
    }
    final base = AppConfig.current.sebookUrl.replaceAll(RegExp(r'/+$'), '');
    await Clipboard.setData(
      ClipboardData(text: '$base/listings/${listing.publicRef}'),
    );
    if (context.mounted) showLotToast(context, 'Lien de l’annonce copié');
  }

  Future<void> _edit(BuildContext context) async {
    final viewModel = context.read<ListingViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyListingForm,
      arguments: ListingFormArgs(listing: listing),
    );
    if (context.mounted) await viewModel.load();
  }

  static String _missing(Listing listing) =>
      '${listing.missingForPublication.map((key) => _missingLabels[key] ?? key).join(', ')}.';

  @override
  Widget build(BuildContext context) {
    final capacity = context.watch<ListingCapacityViewModel>();
    final published = listing.isPublished;
    final blocked = !published && !listing.isComplete;
    final count = listing.capacity ?? 0;
    final publishHint = blocked
        ? 'Il manque : ${listing.missingForPublication.map((key) => _missingLabels[key] ?? key).join(', ')}'
        : published
        ? 'Visible dans la recherche publique'
        : listing.isArchived
        ? 'Archivée : republiez pour la remettre en recherche'
        : 'Prête à être publiée';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LotSheetSection(
          title: 'Visibilité & statut',
          children: [
            LotGroupRow(
              icon: blocked ? LotIcons.lock : LotIcons.gate,
              label: 'Publiée sur le marché',
              hint: publishHint,
              locked: blocked,
              trailing: LotSwitch(
                value: published,
                label: 'Publiée sur le marché',
                onChanged: capacity.busy
                    ? null
                    : (_) => _togglePublish(context),
              ),
            ),
            LotGroupRow(
              icon: LotIcons.tenant,
              label: 'Capacité d’accueil',
              hint: 'Obligatoire pour publier',
              trailing: LotCounter(
                value: count,
                gap: 6,
                valueWidth: 22,
                fontSize: 15,
                minusLabel: 'Moins de personnes',
                plusLabel: 'Plus de personnes',
                onMinus: capacity.busy || count <= ListingCapacityViewModel.min
                    ? null
                    : () => _setCapacity(context, count - 1),
                onPlus: capacity.busy || count >= ListingCapacityViewModel.max
                    ? null
                    : () => _setCapacity(context, count + 1),
              ),
            ),
          ],
        ),
        LotSheetSection(
          title: 'Actions',
          children: [
            LotGroupRow(
              icon: LotIcons.edit,
              label: 'Modifier l’annonce',
              chevron: true,
              onTap: () => _edit(context),
            ),
            LotGroupRow(
              icon: LotIcons.assign,
              label: 'Assigner un locataire',
              hint: 'Créer un bail pour ce bien',
              chevron: true,
              onTap: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyLeaseForm,
              ),
            ),
            LotGroupRow(
              icon: published ? LotIcons.share : LotIcons.lock,
              label: 'Partager l’annonce',
              hint: published
                  ? 'Copier le lien public'
                  : 'Disponible après publication',
              locked: !published,
              onTap: () => _share(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// Bien sans annonce rattachée : l'API ne relie pas une annonce à un bien,
/// la feuille propose donc la création ou la liste des annonces.
class const LotNoListingBlock({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LotSheetSection(
        title: 'Annonce',
        children: [
          const LotGroupRow(
            icon: LotIcons.listing,
            label: 'Aucune annonce liée à ce bien',
            hint: 'Une annonce se crée puis se publie depuis la liste.',
          ),
          LotGroupRow(
            icon: AgIcons.add,
            label: 'Créer une annonce',
            chevron: true,
            onTap: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyListingForm,
              arguments: const ListingFormArgs(),
            ),
          ),
          LotGroupRow(
            icon: LotIcons.listing,
            label: 'Voir les annonces',
            chevron: true,
            onTap: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyListingsHome,
            ),
          ),
          LotGroupRow(
            icon: LotIcons.assign,
            label: 'Assigner un locataire',
            hint: 'Créer un bail pour ce bien',
            chevron: true,
            onTap: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyLeaseForm,
            ),
          ),
        ],
      ),
    ],
  );
}
