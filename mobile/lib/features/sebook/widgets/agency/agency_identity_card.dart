import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import '../../models/agency.dart';
import '../home/home_style.dart';
import '../home/listing_placeholder.dart';
import '../public/public_controls.dart';
import '../public/public_style.dart';
import '../review/review_summary.dart';

/// Carte d'identité de l'agence (`.inf`), chevauchant le bandeau : vignette,
/// nom, adresse, mentions, trois chiffres et les deux actions de contact.
class const AgencyIdentityCard({
  super.key,
  required final AgencyDetail agency,
  required final VoidCallback onReviews,
  required final VoidCallback? onCall,
  required final VoidCallback? onWrite,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final since = agency.memberSince;
    final rating = agency.rating;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HomeColors.white,
        borderRadius: BorderRadius.circular(PublicLayout.radius),
        border: Border.all(color: PublicColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const SizedBox.square(
                dimension: 56,
                child: ListingPlaceholder(radius: 10),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        agency.name,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 20 / 16,
                          fontWeight: FontWeight.w600,
                          color: HomeColors.text,
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1.5),
                          child: Icon(
                            PublicIcons.pin,
                            size: 13,
                            color: HomeColors.muted,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            agency.fullAddress,
                            style: PublicText.caption,
                          ),
                        ),
                      ],
                    ),
                    if (agency.verified || since != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (agency.verified)
                              const PublicBadge(
                                text: 'Agence vérifiée',
                                color: PublicColors.ok,
                                icon: PublicIcons.verified,
                              ),
                            if (since != null)
                              PublicBadge(
                                text:
                                    'Membre depuis le ${DateFormat('d MMMM yyyy', Formatters.locale).format(since)}',
                                color: HomeColors.muted,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          _Stats(agency: agency, rating: rating, onReviews: onReviews),
          if (onCall != null || onWrite != null)
            Row(
              spacing: 8,
              children: [
                if (onCall != null)
                  Expanded(
                    child: PublicButton(
                      label: 'Appeler',
                      icon: PublicIcons.phone,
                      onPressed: onCall!,
                    ),
                  ),
                if (onWrite != null)
                  Expanded(
                    child: PublicButton(
                      label: 'Écrire',
                      icon: PublicIcons.chat,
                      filled: true,
                      onPressed: onWrite!,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class const _Stats({
  required final AgencyDetail agency,
  required final AgencyRating? rating,
  required final VoidCallback onReviews,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final reviews = rating;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: PublicColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Stat(
                  value: Text('${agency.listingsCount}', style: _valueStyle),
                  label: 'annonces',
                  semantics: '${agency.listingsCount} annonces',
                ),
              ),
              const _Divider(),
              Expanded(
                child: Semantics(
                  button: true,
                  label: reviews == null
                      ? 'Aucun avis'
                      : 'Note ${reviewAverage(reviews.average)} sur 5, '
                            '${reviewCount(reviews.count)}. Voir les avis',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onReviews,
                    child: _Stat(
                      value: reviews == null
                          ? const Text('—', style: _valueStyle)
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 3,
                              children: [
                                const Icon(
                                  PublicIcons.star,
                                  size: 14,
                                  color: HomeColors.accent,
                                ),
                                Flexible(
                                  child: Text(
                                    reviewAverage(reviews.average),
                                    style: _valueStyle,
                                  ),
                                ),
                              ],
                            ),
                      label: reviews == null
                          ? 'aucun avis'
                          : reviewCount(reviews.count),
                    ),
                  ),
                ),
              ),
              const _Divider(),
              Expanded(
                child: _Stat(
                  value: Text('${agency.shortTermCount}', style: _valueStyle),
                  label: 'en courte durée',
                  semantics: '${agency.shortTermCount} en courte durée',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _valueStyle = TextStyle(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: HomeColors.text,
  );
}

class const _Stat({
  required final Widget value,
  required final String label,
  final String? semantics,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        value,
        Text(label, textAlign: TextAlign.center, style: PublicText.tiny),
      ],
    );
    return Center(
      child: semantics == null
          ? content
          : Semantics(label: semantics, excludeSemantics: true, child: content),
    );
  }
}

class const _Divider() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 1, child: ColoredBox(color: PublicColors.line));
}
