import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../models/agency_intervention.dart';
import '../../../models/intervention_detail.dart';
import '../flows/visit_flows.dart';
import 'contact_buttons.dart';
import 'detail_widgets.dart';

const _plannable = {
  InterventionStatus.approved,
  InterventionStatus.scheduled,
  InterventionStatus.inProgress,
};

PillTone _tone(VisitStatus status) => switch (status) {
  VisitStatus.confirmed || VisitStatus.done => PillTone.success,
  VisitStatus.rescheduleRequested => PillTone.warning,
  VisitStatus.cancelled || VisitStatus.noShow => PillTone.danger,
  VisitStatus.proposed => PillTone.info,
};

class const VisitsTab({
  super.key,
  required final InterventionDetail detail,
  required final VisitFlows flows,
  required final bool canAct,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final canPlan = canAct && _plannable.contains(detail.status);
    final visits = [...detail.visits]
      ..sort((a, b) => b.scheduledOn.compareTo(a.scheduledOn));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canPlan)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Planifier une visite',
                onPressed: () => flows.plan(context, detail),
              ),
            ),
          )
        else if (canAct && detail.visits.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.lg),
            child: InlineMessage(
              message: 'Une visite se planifie une fois les travaux approuvés (statut Approuvée, Planifiée ou En cours).',
              tone: PillTone.info,
            ),
          ),
        DetailSection(
          title: 'Visites',
          emptyMessage: 'Aucune visite pour le moment.',
          rows: [
            for (final visit in visits)
              DetailRow(
                child: _VisitEntry(
                  visit: visit,
                  conflict: detail.visits.any(visit.conflictsWith),
                  flows: flows,
                  canAct: canAct,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class const _VisitEntry({
  required final InterventionVisit visit,
  required final bool conflict,
  required final VisitFlows flows,
  required final bool canAct,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = visit.status;
    final open = status.isOpen;
    final confirmable =
        status == VisitStatus.proposed ||
        status == VisitStatus.rescheduleRequested;
    Widget action(String label, VoidCallback onPressed) => AppButton(
      label: label,
      style: AppButtonStyle.ghost,
      onPressed: onPressed,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        TitleAmount(title: visit.when),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            StatusPill(label: status.label, tone: _tone(status)),
            if (visit.presenceRequired)
              const StatusPill(label: 'Présence requise'),
          ],
        ),
        if (visit.contactName != null || visit.contactPhone != null)
          MutedText(
            'Contact : ${[?visit.contactName, ?visit.contactPhone].join(' · ')}',
          ),
        if (status == VisitStatus.rescheduleRequested)
          InlineMessage(
            message:
                'Le locataire demande un report${visit.requestedWhen == null ? '' : ' au ${visit.requestedWhen}'}.',
            tone: PillTone.warning,
          ),
        if (conflict)
          const InlineMessage(
            message: 'Conflit : ce prestataire a déjà une visite à la même date et au même créneau.',
            tone: PillTone.warning,
          ),
        if (visit.contactPhone != null && open)
          ContactButtons(phone: visit.contactPhone),
        if (canAct && open)
          RowActions(
            children: [
              if (confirmable)
                action(
                  status == VisitStatus.rescheduleRequested
                      ? 'Accepter le report'
                      : 'Confirmer',
                  () => flows.confirm(context, visit),
                ),
              if (status == VisitStatus.confirmed) ...[
                action('Marquer faite', () => flows.markDone(context, visit)),
                action('Absent', () => flows.noShow(context, visit)),
              ],
              action('Contre-proposer', () => flows.counter(context, visit)),
              action('Annuler', () => flows.cancel(context, visit)),
            ],
          ),
      ],
    );
  }
}
