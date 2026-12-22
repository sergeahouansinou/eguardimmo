import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';

class const _Entry({
  required final String text,
  required final String who,
  required final String date,
  required final IconData icon,
  required final bool mine,
}) {}

/// Chronologie : pastille de 24 px reliée par un trait de 2 px.
class const RequestTimeline({
  super.key,
  required final TenantIntervention request,
}) extends StatelessWidget {
  List<_Entry> _entries() {
    final events = request.events ?? const <RequestEvent>[];
    final kinds = {for (final e in events) e.kind};
    final closingKind = switch (request.state) {
      RequestState.done => 'completed',
      RequestState.declined => 'declined',
      RequestState.cancelled => 'cancelled',
      _ => null,
    };
    final day = Formatters.dateLong(request.reportedOn);
    return [
      if (!kinds.contains('reported'))
        _Entry(
          text: 'Signalement envoyé : ${request.title}',
          who: 'Vous',
          date: day,
          icon: SpIcons.camera,
          mine: true,
        ),
      for (final e in events)
        _Entry(
          text: e.text,
          who: e.byTenant ? 'Vous' : 'Votre gestionnaire',
          date: Formatters.dateTime(e.createdAt.toLocal()),
          icon: e.kind == 'comment' || e.kind == 'reported'
              ? (e.kind == 'reported' ? SpIcons.camera : SpIcons.chat)
              : SpIcons.checkCircle,
          mine: e.byTenant,
        ),
      if (closingKind != null && !kinds.contains(closingKind))
        _Entry(
          text: switch (closingKind) {
            'completed' => 'Intervention terminée',
            'declined' =>
              'Demande classée sans suite${request.declineReason == null ? '' : ' : ${request.declineReason}'}',
            _ => 'Demande annulée',
          },
          who: 'Votre gestionnaire',
          date: request.completedOn == null
              ? ''
              : Formatters.dateLong(request.completedOn!),
          icon: closingKind == 'completed'
              ? SpIcons.checkCircle
              : SpIcons.close,
          mine: false,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries();
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Column(
                  children: [
                    SpIco(
                      icon: entries[i].icon,
                      tone: entries[i].mine
                          ? StatusTone.neutral
                          : StatusTone.info,
                      size: 24,
                      radius: 12,
                      glyph: 13,
                    ),
                    if (i < entries.length - 1)
                      const Expanded(
                        child: SizedBox(
                          width: 2,
                          child: ColoredBox(color: SpColors.rule),
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: i < entries.length - 1 ? 12 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entries[i].text,
                          style: SpText.row.copyWith(
                            height: 18 / 13,
                            fontWeight: FontWeight.w500,
                            color: HomeColors.text,
                          ),
                        ),
                        Text(
                          [
                            entries[i].who,
                            if (entries[i].date.isNotEmpty) entries[i].date,
                          ].join(' · '),
                          style: SpText.tiny,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
