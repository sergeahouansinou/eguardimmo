import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/timeline.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_end_request.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_format.dart';
import 'mandate_cards.dart';

class const MandateSummaryCard({
  super.key,
  required final MandateDetail detail,
  required final VoidCallback onOpenMandant,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mandate = detail.summary;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textMuted,
    );
    return InfoCard(
      onTap: onOpenMandant,
      semanticLabel: 'Mandant ${mandate.mandant.displayName}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MandateStatusPills(mandate: mandate),
          const SizedBox(height: AppSpacing.sm),
          Text(mandate.mandant.displayName, style: theme.textTheme.titleMedium),
          Text('${mandate.reference} · ${mandate.typeLabel}', style: muted),
          Text(mandatePeriod(mandate), style: muted),
        ],
      ),
    );
  }
}

class const EndRequestNotice({
  super.key,
  required final MandateEndRequest request,
  required final bool canDismiss,
  required final bool busy,
  required final VoidCallback onDismiss,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!request.isPending) {
      return InlineMessage(
        tone: PillTone.info,
        message:
            'Dernière demande de fin du propriétaire : ${request.status.label.toLowerCase()}${request.decisionNote == null ? '' : ' — « ${request.decisionNote} »'}.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InlineMessage(
          tone: PillTone.warning,
          message:
              'Le propriétaire demande la fin du mandat (${Formatters.dateLong(request.requestedAt.toLocal())})${request.reason == null ? '' : ' : « ${request.reason} »'}.',
        ),
        if (canDismiss)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: busy ? null : onDismiss,
              child: const Text('Écarter la demande'),
            ),
          ),
      ],
    );
  }
}

class const ConditionsSection({super.key, required final MandateDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mandate = detail.summary;
    return SectionCard(
      title: 'Période et renouvellement',
      children: [
        KeyValueRow(
          label: 'Début',
          value: Formatters.dateLong(mandate.startsOn),
        ),
        KeyValueRow(label: 'Fin', value: Formatters.dateLong(mandate.endDate)),
        KeyValueRow(
          label: 'Renouvellement',
          value: mandate.tacitRenewal
              ? 'Tacite, ${detail.renewalMonths} mois'
              : 'Exprès',
        ),
        KeyValueRow(label: 'Préavis', value: '${detail.noticeMonths} mois'),
        KeyValueRow(
          label: 'Signé le',
          value: detail.signedOn == null
              ? 'Non signé'
              : Formatters.dateLong(detail.signedOn!),
        ),
        KeyValueRow(label: 'Devise', value: mandate.currency),
        if (detail.note case final note? when note.isNotEmpty)
          KeyValueRow(label: 'Note', value: note),
      ],
    );
  }
}

class const FeesSection({
  super.key,
  required final MandateDetail detail,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final terms = detail.summary.terms;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Honoraires',
          trailing: trailing,
          children: terms == null
              ? [
                  const KeyValueRow(
                    label: 'Conditions',
                    value: 'Aucune en vigueur',
                  ),
                ]
              : [
                  KeyValueRow(label: 'Honoraires', value: terms.feeText),
                  KeyValueRow(
                    label: 'Base de calcul',
                    value: (terms.feeBase ?? FeeBase.rent).label,
                  ),
                  KeyValueRow(label: 'Taxes', value: terms.taxMode.label),
                  KeyValueRow(
                    label: 'Minimum mensuel',
                    value: terms.feeMinimum.text,
                  ),
                  KeyValueRow(
                    label: 'Jour de reversement',
                    value: 'le ${terms.payoutDay} du mois',
                  ),
                  KeyValueRow(
                    label: 'Plafond de travaux',
                    value: terms.worksLimit.text,
                  ),
                  if (terms.lettingFeeBasisPoints case final rate?)
                    KeyValueRow(
                      label: 'Mise en location',
                      value: BasisPoints.text(rate),
                    ),
                  if (terms.worksFeeBasisPoints case final rate?)
                    KeyValueRow(
                      label: 'Honoraires sur travaux',
                      value: BasisPoints.text(rate),
                    ),
                ],
        ),
        if (detail.termsHistory.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          Timeline(
            entries: [
              for (final term in detail.termsHistory.reversed)
                TimelineEntry(
                  title: term.reason.label,
                  meta: term.validTo == null
                      ? 'Depuis le ${Formatters.dateLong(term.validFrom)}'
                      : 'Du ${Formatters.dateLong(term.validFrom)} au ${Formatters.dateLong(term.validTo!)}',
                  body: term.feeText,
                  tone: term.validTo == null
                      ? PillTone.success
                      : PillTone.neutral,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class const TerminationSection({
  super.key,
  required final MandateTermination termination,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Fin du mandat',
    children: [
      KeyValueRow(
        label: 'Préavis donné le',
        value: Formatters.dateLong(termination.noticeGivenOn),
      ),
      if (termination.effectiveOn case final date?)
        KeyValueRow(label: 'Effective le', value: Formatters.dateLong(date)),
      KeyValueRow(label: 'Motif', value: termination.reason),
      if (termination.note case final note? when note.isNotEmpty)
        KeyValueRow(label: 'Note', value: note),
    ],
  );
}
