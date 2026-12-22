import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/routes/router_manager.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../../models/visit_request.dart';
import '../../utils/account_dates.dart';
import 'history_place_line.dart';
import 'history_thumb.dart';

String visitTitle(VisitRequest visit) =>
    visit.listing?.title ?? 'Annonce indisponible';

/// Carte `.vs` d'une demande de visite : annonce, statut, créneau demandé,
/// message et deux actions.
class const VisitCard({super.key, required final VisitRequest visit})
    extends StatelessWidget {
  void _openListing(BuildContext context, String ref) =>
      Navigator.pushNamed<Object?>(
        context,
        RouteName.listing,
        arguments: ListingArgs(ref),
      );

  @override
  Widget build(BuildContext context) {
    final listing = visit.listing;
    final message = visit.message;
    final place = [?listing?.city, ?listing?.hostName].join(' · ');
    final answered = visit.status == VisitStatus.answered;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              HistoryThumb(
                width: 64,
                height: 64,
                radius: 10,
                coverUrl: listing?.coverUrl,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Text(
                            visitTitle(visit),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PlancheText.t1.copyWith(
                              fontSize: 13,
                              height: 18 / 13,
                            ),
                          ),
                        ),
                        Flexible(
                          child: PlancheBadge(
                            label: visit.status.label,
                            tone: answered
                                ? PlancheTone.ok
                                : PlancheTone.warning,
                          ),
                        ),
                      ],
                    ),
                    if (place.isNotEmpty) HistoryPlaceLine(text: place),
                    if (listing != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text.rich(
                          TextSpan(
                            text: Formatters.moneyCompact(
                              listing.price.minor,
                              currency: listing.price.currency,
                            ),
                            style: PlancheText.t1.copyWith(
                              fontSize: 13,
                              height: 18 / 13,
                            ),
                            children: [
                              TextSpan(
                                text: ' ${listing.priceUnit.short}',
                                style: PlancheText.t3,
                              ),
                            ],
                          ),
                        ),
                      ),
                    Text(
                      'Demandée le ${AccountDates.day(visit.sentAt)}',
                      style: PlancheText.t3,
                    ),
                  ],
                ),
              ),
            ],
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: PlancheColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  spacing: 6,
                  children: [
                    const ExcludeSemantics(
                      child: Icon(
                        PlancheIcons.calendar,
                        size: 14,
                        color: PlancheColors.accentDark,
                      ),
                    ),
                    Expanded(child: Text(visit.slot, style: PlancheText.t2)),
                  ],
                ),
              ),
            ),
          ),
          if (message != null && message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(message, style: PlancheText.t2),
            ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: PlancheGhostButton(
                  label: 'Voir l’annonce',
                  expanded: true,
                  onPressed: listing != null && listing.available
                      ? () => _openListing(context, listing.ref)
                      : null,
                ),
              ),
              Expanded(
                child: PlancheGhostButton(
                  label: 'Écrire à l’agence',
                  expanded: true,
                  onPressed: () => RouterManager.go(
                    Navigator.of(context),
                    RouteName.messages,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
