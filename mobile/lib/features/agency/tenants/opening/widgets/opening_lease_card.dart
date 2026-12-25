import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/brightness.dart';
import '../../../../../core/theme/tokens.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_style.dart';
import '../../../models/portfolio.dart';
import '../models/opening_lease.dart';
import 'opening_icons.dart';

/// Bail concerné (.occ) : vignette, bien, locataire et type, dates, statut.
class const OpeningLeaseCard({super.key, required final OpeningLease lease})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final end = lease.endsOn;
    final dates = end == null
        ? 'Depuis le ${_day(lease.startsOn)}'
        : '${_day(lease.startsOn)} → ${_day(end)}';
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final phase = Text(
      lease.phase.label,
      style: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: _tone(lease.phase),
      ),
    );
    return Semantics(
      container: true,
      label:
          'Bail concerné : ${lease.title}, ${lease.subtitle}, $dates, ${lease.phase.label}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: KitColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: KitColors.border),
        ),
        child: Row(
          spacing: 10,
          children: [
            const _Thumb(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lease.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KitText.title.copyWith(
                      fontSize: 13,
                      height: 18 / 13,
                    ),
                  ),
                  Text(
                    lease.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KitText.sub,
                  ),
                  Text(dates, style: KitText.tiny),
                  if (large) phase,
                ],
              ),
            ),
            if (!large) phase,
          ],
        ),
      ),
    );
  }

  static String _day(DateTime date) =>
      DateFormat('dd MMM yyyy', Formatters.locale).format(date);

  static Color _tone(AgencyLeasePhase phase) => switch (phase) {
    AgencyLeasePhase.running => KitColors.okDark,
    AgencyLeasePhase.notice => const Color(0xFFB54708),
    AgencyLeasePhase.ended => KitColors.muted,
    AgencyLeasePhase.draft || AgencyLeasePhase.upcoming => KitColors.accentDark,
  };
}

class const _Thumb() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            begin: const Alignment(-.35, -1),
            end: const Alignment(.35, 1),
            colors: [
              EgBrightness.pick(
                const Color(0xFFEDF5F7),
                EgTokens.darkActionSubtle,
              ),
              EgBrightness.pick(
                const Color(0xFFDCE9ED),
                EgTokens.darkBorderDefault,
              ),
            ],
          ),
        ),
        child: Icon(
          OpeningIcons.house,
          size: 26,
          color: KitColors.accent.withValues(alpha: .75),
        ),
      ),
    );
  }
}
