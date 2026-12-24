import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../models/agency.dart';
import '../home/home_style.dart';
import '../home/listing_placeholder.dart';
import '../public/public_controls.dart';
import '../public/public_style.dart';

/// Ligne d'agence de la liste (`.ag`) : vignette, nom, adresse, pastilles
/// téléphone et e-mail, nombre d'annonces.
class const AgencyRow({super.key, required final AgencySummary agency})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${agency.name}, ${agency.address}, ${agency.listingsLabel}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => Navigator.pushNamed<Object?>(
          context,
          RouteName.agency,
          arguments: AgencyArgs(agency.ref),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 12,
            children: [
              const SizedBox.square(
                dimension: 52,
                child: ListingPlaceholder(radius: 10),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      agency.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PublicText.body,
                    ),
                    Row(
                      spacing: 3,
                      children: [
                        const Icon(
                          PublicIcons.pin,
                          size: 13,
                          color: HomeColors.muted,
                        ),
                        Expanded(
                          child: Text(
                            agency.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PublicText.caption,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        spacing: 10,
                        children: [
                          if (agency.hasPhone)
                            const Icon(
                              PublicIcons.phone,
                              size: 15,
                              color: HomeColors.accent,
                            ),
                          if (agency.hasEmail)
                            const Icon(
                              PublicIcons.mail,
                              size: 15,
                              color: HomeColors.accent,
                            ),
                          Flexible(
                            child: PublicBadge(
                              text: agency.listingsLabel,
                              color: PublicColors.ok,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                PublicIcons.chevron,
                size: 16,
                color: HomeColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
