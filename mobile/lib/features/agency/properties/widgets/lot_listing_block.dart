import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../leases/models/lease_action_args.dart';
import '../../shared/lookup_models.dart';
import '../../ui/ag_icons.dart';
import '../../visits/listings/models/listing.dart';
import '../../visits/listings/models/listing_enums.dart';
import '../../visits/listings/models/listing_form_args.dart';
import '../../visits/listings/viewmodels/listing_viewmodel.dart';
import '../../visits/viewmodels/guarded_writes.dart';
import '../models/drafts.dart';
import '../models/lot_args.dart';
import '../models/property_wizard_args.dart';
import '../models/unit.dart';
import '../services/units_service.dart';
import '../viewmodels/listing_actions_viewmodel.dart';
import '../viewmodels/listing_target_viewmodel.dart';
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

Future<void> _assignTenant(
  BuildContext context, {
  required String organization,
  required String? unitId,
}) async {
  LeaseFormArgs? args;
  if (unitId != null) {
    try {
      final unit = await context.read<UnitsService>().unit(
        organization,
        unitId,
      );
      args = LeaseFormArgs(
        unit: UnitOption(
          id: unit.id,
          reference: unit.summary.reference,
          propertyId: unit.summary.propertyId,
          propertyName: unit.summary.propertyName,
          typeLabel: unit.summary.type.label,
        ),
      );
    } on ApiException catch (error) {
      if (context.mounted) {
        showLotToast(context, ApiErrorText.of(error), error: true);
      }
      return;
    } on FormatException {
      if (context.mounted) {
        showLotToast(context, AsyncViewModel.genericFailure, error: true);
      }
      return;
    }
  }
  if (!context.mounted) return;
  await Navigator.pushNamed<Object?>(
    context,
    RouteName.agencyLeaseForm,
    arguments: args,
  );
}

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
    final unitId = listing.unitId;
    await (unitId == null
        ? Navigator.pushNamed<Object?>(
            context,
            RouteName.agencyListingForm,
            arguments: ListingFormArgs(listing: listing),
          )
        : Navigator.pushNamed<Object?>(
            context,
            RouteName.agencyPropertyWizard,
            arguments: PropertyWizardArgs(unitId: unitId),
          ));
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
              onTap: () => _assignTenant(
                context,
                organization: context.read<ListingViewModel>().organization,
                unitId: listing.unitId,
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

/// Lot sans annonce active : création (assistant en édition, qui l'attache au
/// lot), liste des annonces et bail ; sans lot, ajout d'un lot d'abord.
class const LotNoListingBlock({
  super.key,
  final String? unitId,
  final String? propertyId,
}) extends StatelessWidget {
  Future<void> _create(BuildContext context) async {
    final target = context.read<ListingTargetViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPropertyWizard,
      arguments: PropertyWizardArgs(unitId: unitId),
    );
    if (context.mounted) await target.load();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LotSheetSection(
        title: 'Annonce',
        children: [
          LotGroupRow(
            icon: LotIcons.listing,
            label: unitId == null
                ? 'Aucun lot actif dans ce bien'
                : 'Aucune annonce liée à ce lot',
            hint: unitId == null
                ? 'Ajoutez un lot avant de créer son annonce.'
                : 'Créez-la ici, puis publiez-la.',
          ),
          if (unitId != null)
            LotGroupRow(
              icon: AgIcons.add,
              label: 'Créer une annonce',
              chevron: true,
              onTap: () => _create(context),
            )
          else if (propertyId != null)
            LotGroupRow(
              icon: AgIcons.add,
              label: 'Ajouter un lot',
              chevron: true,
              onTap: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyUnitForm,
                arguments: UnitFormArgs(propertyId: propertyId),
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
            onTap: () => _assignTenant(
              context,
              organization: context.read<ListingTargetViewModel>().organization,
              unitId: unitId,
            ),
          ),
        ],
      ),
    ],
  );
}

/// Bien de plusieurs lots : l'annonce se gère lot par lot.
class const LotChoiceBlock({
  super.key,
  required final List<UnitSummary> units,
  required final ListingActionsArgs args,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LotSheetSection(
    title: 'Choisissez le lot',
    children: [
      for (final unit in units)
        LotGroupRow(
          icon: LotIcons.listing,
          label: unit.reference,
          hint: unit.type.label,
          chevron: true,
          onTap: () => Navigator.pushReplacementNamed<Object?, Object?>(
            context,
            RouteName.agencyListingActions,
            arguments: ListingActionsArgs(
              unitId: unit.id,
              propertyId: args.propertyId,
              propertyName: args.propertyName,
            ),
          ),
        ),
    ],
  );
}
