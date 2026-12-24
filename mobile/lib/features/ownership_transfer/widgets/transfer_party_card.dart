import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

/// Ligne `.pp` : une agence ou une personne, son détail et un badge. `mine`
/// la pose sur fond blanc avec le filet teal (`.pp.me`).
class const TransferPartyCard({
  super.key,
  required final String title,
  required final PlancheBadge badge,
  final String? subtitle,
  final String? initials,
  final bool mine = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = subtitle;
    final letters = initials;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PlancheText.t1,
        ),
        if (detail != null)
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PlancheText.t2,
          ),
        if (stacked)
          Padding(padding: const EdgeInsets.only(top: 2), child: badge),
      ],
    );
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine ? PlancheColors.white : null,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: mine ? PlancheColors.accent : const Color(0x00000000),
          ),
        ),
        child: Row(
          spacing: 12,
          children: [
            letters == null
                ? const _AgencyThumb()
                : PlancheAvatar(initials: letters),
            Expanded(child: text),
            if (!stacked) badge,
          ],
        ),
      ),
    );
  }
}

class const _AgencyThumb() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: PlancheColors.infoTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const ExcludeSemantics(
        child: Icon(PlancheIcons.house, size: 22, color: PlancheColors.accent),
      ),
    );
  }
}
