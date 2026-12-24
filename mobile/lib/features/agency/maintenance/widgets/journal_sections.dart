import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../models/intervention_detail.dart';
import '../../models/intervention_parts.dart';
import '../../shared/planche/planche.dart';
import '../models/journal_detail.dart';
import 'journal_badges.dart';

String _day(DateTime? day) => day == null ? '—' : Formatters.dateLong(day);

PlancheTone _visitTone(VisitStatus status) => switch (status) {
  VisitStatus.confirmed || VisitStatus.done => PlancheTone.ok,
  VisitStatus.proposed ||
  VisitStatus.rescheduleRequested => PlancheTone.warning,
  VisitStatus.cancelled || VisitStatus.noShow => PlancheTone.danger,
};

PlancheTone _quoteTone(QuoteStatus status) => switch (status) {
  QuoteStatus.accepted => PlancheTone.ok,
  QuoteStatus.received || QuoteStatus.submitted => PlancheTone.info,
  QuoteStatus.refused => PlancheTone.danger,
  QuoteStatus.expired || QuoteStatus.superseded => PlancheTone.neutral,
};

Widget _withBadge(String text, PlancheBadge badge) => Wrap(
  alignment: WrapAlignment.end,
  crossAxisAlignment: WrapCrossAlignment.center,
  spacing: 6,
  children: [
    Text(text, textAlign: TextAlign.end, style: PlancheText.kvrValue),
    badge,
  ],
);

/// En-tête de la fiche : statut, nature, priorité, référence, titre et
/// description.
class const JournalSummary(final JournalDetail journal, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = journal.detail;
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          PlancheBadgeRow(
            badges: [
              journalStatusBadge(detail.status),
              PlancheBadge(label: journal.natureLabel),
              journalPriorityBadge(detail.priority),
            ],
            trailing: Align(
              alignment: Alignment.centerRight,
              child: Text(
                detail.summary.reference,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t3,
              ),
            ),
          ),
          Text(
            detail.summary.title,
            style: PlancheText.heading.copyWith(fontSize: 15, height: 21 / 15),
          ),
          Text(detail.description, style: PlancheText.t2),
        ],
      ),
    );
  }
}

class const JournalInfo(final InterventionDetail detail, {super.key})
    extends StatelessWidget {
  String get _committed {
    final ceiling = detail.ceiling;
    if (ceiling == null) return detail.committed.text;
    final under = detail.committed.minor <= ceiling.minor;
    return '${detail.committed.text} · ${under ? 'sous' : 'au-dessus du'} le plafond';
  }

  @override
  Widget build(BuildContext context) => PlancheCard(
    child: PlancheKvrList(
      rows: [
        ('Lot', detail.summary.unitLabel),
        (
          'Origine',
          detail.summary.reportedByTenant
              ? 'Signalée par le locataire'
              : 'Créée par l’équipe',
        ),
        ('Responsabilité', detail.responsibility.label),
        ('Échéance', _day(detail.dueOn)),
        ('Démarrée', _day(detail.startedOn)),
        ('Estimation', detail.summary.estimatedAmount?.text ?? '—'),
        ('Plafond du mandat', detail.ceiling?.text ?? '—'),
        ('Engagé', _committed),
      ],
    ),
  );
}

class const JournalEquipmentCard({
  super.key,
  required final InterventionEquipment equipment,
  required final String category,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    boxed: true,
    onTap: onTap,
    child: Semantics(
      button: true,
      label: '${equipment.name}, $category · ${equipment.reference}',
      excludeSemantics: true,
      child: Row(
        spacing: 12,
        children: [
          const PlancheIco(icon: PlancheIcons.box),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(equipment.name, style: PlancheText.t1),
                Text(
                  '$category · ${equipment.reference}',
                  style: PlancheText.t2,
                ),
              ],
            ),
          ),
          const Icon(
            PlancheIcons.chevron,
            size: 15,
            color: PlancheColors.chevron,
          ),
        ],
      ),
    ),
  );
}

class const JournalSupplier(final InterventionDetail detail, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final visit = detail.openVisit ?? detail.visits.firstOrNull;
    final quote = [
      for (final quote in detail.quotes)
        if (quote.kind == QuoteKind.initial) quote,
    ].firstOrNull;
    return PlancheCard(
      child: Column(
        children: [
          PlancheKvr(
            label: 'Prestataire',
            value: detail.summary.supplierName ?? 'Non assigné',
          ),
          PlancheKvr(
            label: 'Visite',
            value: visit == null ? '—' : null,
            valueWidget: visit == null
                ? null
                : _withBadge(
                    visit.when,
                    PlancheBadge(
                      label: visit.status.label,
                      tone: _visitTone(visit.status),
                    ),
                  ),
          ),
          PlancheKvr(
            label: 'Devis initial',
            value: quote == null ? '—' : null,
            divider: false,
            valueWidget: quote == null
                ? null
                : _withBadge(
                    quote.totalGross.text,
                    PlancheBadge(
                      label: quote.status.label,
                      tone: _quoteTone(quote.status),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class const JournalChecklist({
  super.key,
  required final List<ChecklistItem> items,
  required final ValueChanged<ChecklistItem>? onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    boxed: true,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    child: Column(
      children: [
        for (final item in items)
          PlancheCheckRow(
            label: item.label,
            checked: item.done,
            onChanged: onToggle == null ? null : (_) => onToggle!(item),
          ),
      ],
    ),
  );
}

class const JournalHistory(final List<InterventionEvent> events, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final event in events)
          PlancheTimelineItem(
            title: event.kind.label,
            date:
                '${Formatters.dateLong(event.createdAt)} · ${event.actor.label}',
          ),
      ],
    ),
  );
}
