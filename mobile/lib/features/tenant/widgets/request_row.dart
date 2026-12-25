import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';
import 'request_presentation.dart';

/// Ligne d'un incident : urgence, état, rendez-vous, titre, lieu et nature,
/// ancienneté ou date de résolution.
class const RequestRow({
  super.key,
  required final TenantIntervention request,
  required final DateTime now,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = request;
    final place = [r.place, ?r.natureLabel].join(' · ');
    return Semantics(
      button: true,
      label: 'Ouvrir ${r.title}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 5,
                  children: [
                    Row(
                      spacing: 10,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            children: [
                              if (r.urgency case final urgency?)
                                StatusLine(
                                  parts: [
                                    StatusPart(
                                      urgency.shortLabel,
                                      urgency.tone,
                                    ),
                                  ],
                                ),
                              StatusLine(
                                parts: [
                                  StatusPart(r.state.shortLabel, r.state.tone),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (r.visits.isNotEmpty)
                          Flexible(
                            child: Text(
                              '${r.visits.length} rendez-vous',
                              style: SpText.tiny,
                            ),
                          ),
                      ],
                    ),
                    Text(
                      r.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SpText.row.copyWith(
                        height: 18 / 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      spacing: 4,
                      children: [
                        Icon(SpIcons.wrench, size: 12, color: HomeColors.text2),
                        Expanded(
                          child: Text(
                            place,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SpText.tiny.copyWith(
                              color: HomeColors.text2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: _Meta(
                            SpIcons.calendar,
                            reportedAgo(r.reportedOn, now),
                          ),
                        ),
                        if (r.state == RequestState.done &&
                            r.completedOn != null)
                          Flexible(
                            child: _Meta(
                              SpIcons.checkCircle,
                              'Résolue le ${SpDates.dayMonth(r.completedOn!)}',
                              color: HomeColors.accentDark,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 34,
              child: Icon(
                SpIcons.chevron,
                size: 15,
                color: EgBrightness.pick(
                  const Color(0xFF9AAAAE),
                  EgTokens.darkTextSubtle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Meta(final IconData icon, final String text, {Color? color})
    extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? HomeColors.muted;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Icon(icon, size: 12, color: color),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SpText.tiny.copyWith(color: color),
        ),
      ),
    ],
  );
}
