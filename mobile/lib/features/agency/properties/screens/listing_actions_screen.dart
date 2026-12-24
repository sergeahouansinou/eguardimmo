import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../../visits/listings/models/listing.dart';
import '../../visits/listings/services/listings_service.dart';
import '../../visits/listings/viewmodels/listing_viewmodel.dart';
import '../models/lot_args.dart';
import '../models/rights.dart';
import '../viewmodels/listing_actions_viewmodel.dart';
import '../viewmodels/listing_target_viewmodel.dart';
import '../widgets/lot_controls.dart';
import '../widgets/lot_listing_block.dart';
import '../widgets/lot_property_zone.dart';
import '../widgets/lot_sheet.dart';

/// Gestion de l'annonce d'un bien : feuille posée sur un fond voilé, comme la
/// maquette ; toucher le voile ou « Fermer » revient à l'écran précédent.
class const ListingActionsScreen({
  super.key,
  required final ListingActionsArgs args,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (args.listingId != null) return _ListingSheet(args: args);
    final target = context.watch<ListingTargetViewModel>();
    final found = target.state.dataOrNull?.listing;
    if (found == null) {
      return _Shell(
        args: args,
        listing: null,
        body: AsyncBody<ListingTarget>(
          state: target.state,
          onRetry: target.load,
          skeleton: SkeletonKind.compact,
          builder: (context, data) => data.choices.length > 1
              ? LotChoiceBlock(units: data.choices, args: args)
              : LotNoListingBlock(
                  unitId: data.unitId,
                  propertyId: args.propertyId,
                ),
        ),
      );
    }
    return MultiProvider(
      key: ValueKey('annonce-${found.id}'),
      providers: [
        ChangeNotifierProvider(
          create: (c) => ListingViewModel(
            c.read<ListingsService>(),
            c.read<ListingTargetViewModel>().organization,
            found.id,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (c) => ListingCapacityViewModel(
            c.read<ListingsService>(),
            c.read<ListingTargetViewModel>().organization,
            c.read<ListingViewModel>(),
          ),
        ),
      ],
      child: _ListingSheet(args: args),
    );
  }
}

class const _ListingSheet({required final ListingActionsArgs args})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _Shell(
    args: args,
    listing: context.watch<ListingViewModel>().state.dataOrNull,
    body: const LotListingBlock(),
  );
}

class const _Shell({
  required final ListingActionsArgs args,
  required final Listing? listing,
  required final Widget body,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final canWrite =
        context
            .watch<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final close = Navigator.of(context).maybePop;
    return Scaffold(
      backgroundColor: Color.alphaBlend(AgColors.veil, AgColors.background),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: 'Fermer',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: close,
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AgLayout.sheetInset,
                  0,
                  AgLayout.sheetInset,
                  18,
                ),
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  label: 'Gestion de l’annonce',
                  child: AgSheetSurface(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AgSheetHeader(
                            title: 'Gestion de l’annonce',
                            subtitle: _subtitle(listing),
                            badge: switch (listing) {
                              null => null,
                              final Listing found => LotBadge(
                                found.status.label,
                                tone: listingTone(found.status),
                              ),
                            },
                          ),
                          body,
                          if (args.propertyId != null && canWrite)
                            LotPropertyZone(onArchived: close),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: LotMenuRow(
                              icon: AgIcons.close,
                              label: 'Fermer',
                              muted: true,
                              onTap: close,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _subtitle(Listing? listing) {
    final name = args.propertyName ?? listing?.name;
    final where = listing?.where;
    final parts = [?name, ?where];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
