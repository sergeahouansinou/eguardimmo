import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';

PillTone listingTone(ListingStatus status) => switch (status) {
  ListingStatus.published => PillTone.success,
  ListingStatus.draft => PillTone.warning,
  ListingStatus.archived => PillTone.neutral,
};

class const ListingTile({
  super.key,
  required final ListingRow row,
  required final DisplayMode mode,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final listing = row.listing;
    final leads = row.leads.total == 0
        ? null
        : '${row.leads.total} demande${row.leads.total > 1 ? 's' : ''}'
              '${row.leads.fresh > 0 ? ' dont ${row.leads.fresh} '
                        'nouvelle${row.leads.fresh > 1 ? 's' : ''}' : ''}';
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: listing.name,
        trailing: listing.price?.text,
        subtitle: [listing.status.label, ?listing.where].join(' · '),
        onTap: onTap,
      );
    }
    return RegisterRow(
      title: listing.name,
      amount: listing.price?.text,
      subtitle: [
        listing.category.label,
        listing.kind.label,
        if (listing.price != null) listing.kind.unitLabel,
        ?listing.where,
      ].join(' · '),
      status: StatusPill(
        label: listing.status.label,
        tone: listingTone(listing.status),
      ),
      note: leads,
      onTap: onTap,
    );
  }
}
