import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';

StatusPart visitStatus(VisitStatus status) => switch (status) {
  VisitStatus.proposed => StatusPart(status.label, StatusTone.warn),
  VisitStatus.confirmed => StatusPart(status.label, StatusTone.ok),
  VisitStatus.rescheduleRequested => StatusPart(status.label, StatusTone.info),
  VisitStatus.done => StatusPart(status.label, StatusTone.ok),
  VisitStatus.cancelled ||
  VisitStatus.noShow => StatusPart(status.label, StatusTone.neutral),
};

String visitDay(DateTime day) {
  final text = DateFormat('EEEE d MMM yyyy', Formatters.locale).format(day);
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

/// Rendez-vous d'intervention : jour, créneau, statut ; si la visite est
/// proposée, les deux actions « Autre créneau » et « Confirmer ».
class const RequestVisitCard({
  super.key,
  required final RequestVisit visit,
  required final bool busy,
  required final VoidCallback onConfirm,
  required final VoidCallback onReschedule,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = [
      slotLabel(visit.slot)[0].toUpperCase() +
          slotLabel(visit.slot).substring(1),
      if (visit.presenceRequired) 'présence requise',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            const SpIco(icon: SpIcons.calendar, size: 28, radius: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(visitDay(visit.scheduledOn), style: SpText.strong),
                  Text(detail, style: SpText.tiny),
                ],
              ),
            ),
            StatusLine(parts: [visitStatus(visit.status)]),
          ],
        ),
        if (visit.status == VisitStatus.proposed)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: SpButton(
                  label: 'Autre créneau',
                  outline: true,
                  onPressed: busy ? null : onReschedule,
                ),
              ),
              Expanded(
                child: SpButton(
                  label: 'Confirmer',
                  onPressed: busy ? null : onConfirm,
                ),
              ),
            ],
          ),
        if (visit.status == VisitStatus.rescheduleRequested)
          const NoteLine(
            icon: SpIcons.info,
            text: 'Report demandé. L’agence vous recontacte pour fixer un nouveau rendez-vous.',
          ),
      ],
    );
  }
}
