import 'package:flutter/material.dart';

import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../../spaces/widgets/space_thumb.dart';
import '../models/lease_entry.dart';
import '../models/tenant_lease.dart';

StatusPart leaseStatus(LeasePhase phase) => switch (phase) {
  LeasePhase.running => StatusPart(phase.label, StatusTone.ok),
  LeasePhase.notice => StatusPart(phase.label, StatusTone.warn),
  LeasePhase.upcoming => StatusPart(phase.label, StatusTone.info),
  LeasePhase.ended => StatusPart(phase.label, StatusTone.neutral),
};

/// Ligne d'un bail : vignette, titre, adresse, caractéristiques, dates,
/// statut et loyer, reste dû en rouge, chevron.
class const LeaseRow({
  super.key,
  required final LeaseEntry entry,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rent = entry.rent;
    final remaining = entry.remaining;
    final due = entry.dueOn;
    return Semantics(
      button: true,
      label: 'Ouvrir ${entry.title}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const SpThumb(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SpText.strong.copyWith(height: 19 / 14),
                    ),
                    if (entry.address.isNotEmpty)
                      Text(
                        entry.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _line(HomeColors.text2),
                      ),
                    if (entry.facts.isNotEmpty)
                      Wrap(
                        spacing: 10,
                        children: [
                          for (final fact in entry.facts)
                            Text(fact, style: _line(HomeColors.muted)),
                        ],
                      ),
                    Text(entry.dates, style: _line(HomeColors.text2)),
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Row(
                        spacing: 6,
                        children: [
                          Flexible(
                            child: StatusLine(
                              parts: [leaseStatus(entry.lease.phase)],
                            ),
                          ),
                          if (rent != null)
                            Expanded(
                              child: Text(
                                rent.text,
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SpText.amount.copyWith(
                                  fontSize: 14,
                                  height: 19 / 14,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (remaining != null && due != null)
                      Text(
                        'Reste dû ${remaining.text} · ${SpDates.dayMonth(due)}',
                        style: _line(HomeColors.error)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              const SizedBox(
                width: 40,
                height: 72,
                child: Icon(SpIcons.chevron, size: 15, color: HomeColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static TextStyle _line(Color color) =>
      TextStyle(fontSize: 12, height: 17 / 12, color: color);
}
