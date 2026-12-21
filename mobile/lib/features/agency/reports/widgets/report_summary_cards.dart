import 'package:flutter/material.dart';

import '../../../../core/models/money.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/management_report.dart';
import '../models/report_detail.dart';
import 'report_presentation.dart';

class const ReportHeaderCard({
  super.key,
  required final ManagementReport report,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(reportMandant(report), style: theme.textTheme.titleLarge),
        Text(reportPeriod(report), style: theme.textTheme.bodyMedium),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusPill(
              label: report.status.label,
              tone: reportTone(report.status),
            ),
            if (report.number case final number?)
              Text(number, style: theme.textTheme.labelLarge),
            if (report.supersedesId != null)
              const StatusPill(label: 'Rectificatif', tone: PillTone.warning),
          ],
        ),
      ],
    );
  }
}

class const ReportFactsCard({super.key, required final ManagementReport report})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final totals = report.totals;
    final rows = <Widget>[
      if (totals.openingBalance case final Money value)
        KeyValueRow(label: 'Solde d’ouverture', value: value.text),
      if (totals.collected case final Money value)
        KeyValueRow(label: 'Encaissé', value: value.text),
      if (totals.fees case final Money value)
        KeyValueRow(label: 'Honoraires', value: value.text),
      if (totals.works case final Money value)
        KeyValueRow(label: 'Travaux', value: value.text),
      if (totals.adjustments case final Money value)
        KeyValueRow(label: 'Régularisations', value: value.text),
      if (totals.payout case final Money value)
        KeyValueRow(label: 'Reversé', value: value.text),
      if (totals.closingBalance case final Money value)
        KeyValueRow(
          label: 'Solde de clôture',
          value: value.text,
          emphasized: true,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rows.isEmpty)
          const KeyValueRow(
            label: 'Montants',
            value: 'Calculés à la génération',
          )
        else
          RuledFacts(children: rows),
        const SizedBox(height: AppSpacing.md),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Périodicité', value: report.periodKind.label),
            KeyValueRow(
              label: 'Sections',
              value: [for (final s in report.sections) s.label].join(', '),
            ),
            KeyValueRow(
              label: 'Papier à en-tête',
              value: report.options.letterhead ? 'Oui' : 'Non',
            ),
            KeyValueRow(
              label: 'Détail des relances',
              value: report.options.reminderDetail ? 'Oui' : 'Non',
            ),
            KeyValueRow(
              label: 'Quittances jointes',
              value: report.options.receiptsAttached ? 'Oui' : 'Non',
            ),
            KeyValueRow(
              label: 'Mandant notifié',
              value: report.notify ? 'Oui' : 'Non',
            ),
            if (report.generatedAt case final value?)
              KeyValueRow(
                label: 'Généré le',
                value: Formatters.dateTime(value.toLocal()),
              ),
            if (report.publishedAt case final value?)
              KeyValueRow(
                label: 'Publié le',
                value: Formatters.dateTime(value.toLocal()),
              ),
            if (report.firstReadAt case final value?)
              KeyValueRow(
                label: 'Lu par le mandant',
                value: Formatters.dateTime(value.toLocal()),
              )
            else if (report.publishedAt != null)
              const KeyValueRow(
                label: 'Lu par le mandant',
                value: 'Pas encore',
              ),
            if (report.isScheduled)
              KeyValueRow(
                label: 'Publication programmée',
                value: Formatters.dateTime(report.scheduledFor!.toLocal()),
                tone: PillTone.info,
              ),
            if (report.rectificationReason case final value?)
              KeyValueRow(label: 'Motif de rectification', value: value),
          ],
        ),
      ],
    );
  }
}

class const ReportScopeCards({super.key, required final ReportDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        if (detail.units.isNotEmpty)
          SectionCard(
            title: 'Lots (${detail.units.length})',
            children: [
              for (final unit in detail.units)
                KeyValueRow(
                  label: '${unit.propertyName} · ${unit.reference}',
                  value: unit.tenants.isEmpty
                      ? 'Vacant'
                      : unit.tenants.join(', '),
                ),
            ],
          ),
        if (detail.mandates.isNotEmpty)
          SectionCard(
            title: 'Mandats',
            children: [
              for (final mandate in detail.mandates)
                KeyValueRow(
                  label: mandate.reference,
                  value: mandate.statusLabel,
                ),
            ],
          ),
        if (detail.receipts.isNotEmpty)
          SectionCard(
            title: 'Quittances (${detail.receipts.length})',
            children: [
              for (final receipt in detail.receipts)
                KeyValueRow(
                  label: receipt.number,
                  value: Formatters.dateLong(receipt.issuedOn),
                ),
            ],
          ),
      ],
    );
  }
}
