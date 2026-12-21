import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import 'listing_tiles.dart';

class const ListingHeadline({super.key, required final Listing listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(listing.name, style: theme.textTheme.titleLarge),
        StatusPill(
          label: listing.status.label,
          tone: listingTone(listing.status),
        ),
        if (listing.priceText case final price?)
          Text(price, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

class const ListingFacts({super.key, required final Listing listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RuledFacts(
      children: [
        KeyValueRow(label: 'Type', value: listing.kind.label),
        KeyValueRow(label: 'Catégorie', value: listing.category.label),
        KeyValueRow(
          label: 'Ville',
          value: listing.city?.label ?? 'Non renseignée',
        ),
        if (listing.neighbourhood case final area?)
          KeyValueRow(label: 'Quartier', value: area),
        KeyValueRow(
          label: 'Prix ${listing.kind.unitLabel}',
          value: listing.price?.text ?? 'Non renseigné',
        ),
        if (listing.deposit case final deposit?)
          KeyValueRow(label: 'Dépôt de garantie', value: deposit.text),
        KeyValueRow(
          label: 'Capacité d’accueil',
          value: _capacity(listing.capacity),
        ),
        if (listing.areaM2 case final area?)
          KeyValueRow(label: 'Surface', value: '$area m²'),
        if (listing.rooms case final rooms?)
          KeyValueRow(label: 'Pièces', value: '$rooms'),
        if (listing.kind == ListingKind.shortStay)
          KeyValueRow(label: 'Nuits minimum', value: '${listing.minNights}'),
        KeyValueRow(
          label: 'Annulation',
          value: listing.cancellationPolicy.label,
        ),
        KeyValueRow(label: 'Référence', value: listing.publicRef),
        if (listing.publishedAt case final at?)
          KeyValueRow(
            label: 'Publiée le',
            value: Formatters.dateTime(at.toLocal()),
          ),
      ],
    );
  }
}

String _capacity(int? capacity) => switch (capacity) {
  null => 'Non renseignée',
  1 => '1 personne',
  final count => '$count personnes',
};

class const ListingTextBlock({
  super.key,
  required final String title,
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
        SelectableText(text, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}
