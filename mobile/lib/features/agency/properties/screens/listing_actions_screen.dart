import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../../visits/listings/models/listing.dart';
import '../../visits/listings/viewmodels/listing_viewmodel.dart';
import '../models/lot_args.dart';
import '../models/rights.dart';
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
    final listing = args.listingId == null
        ? null
        : context.watch<ListingViewModel>().state.dataOrNull;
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
                            badge: listing == null
                                ? null
                                : LotBadge(
                                    listing.status.label,
                                    tone: listingTone(listing.status),
                                  ),
                          ),
                          if (args.listingId != null)
                            const LotListingBlock()
                          else
                            const LotNoListingBlock(),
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
