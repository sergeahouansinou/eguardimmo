import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../models/certificate.dart';
import '../models/certificate_state.dart';
import '../models/certificate_subject.dart';
import '../models/certificate_type.dart';
import '../models/expiry_text.dart';
import 'subject_label.dart';

/// Faits d'une pièce : objet, référence, émetteur, dates, valeurs du type.
class const CertificateFacts({
  super.key,
  required final Certificate certificate,
  final VoidCallback? onOpenSubject,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final today = context.read<AppClock>().now();
    final expiresOn = certificate.expiresOn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Pièce'),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Type', value: certificate.type.label),
            _SubjectRow(subject: certificate.subject, onOpen: onOpenSubject),
            if (certificate.reference case final reference?)
              KeyValueRow(label: 'Référence', value: reference),
            if (certificate.issuer case final issuer?)
              KeyValueRow(
                label: 'Émetteur',
                value: issuer.name ?? 'Tiers sans nom',
              ),
            KeyValueRow(
              label: 'Émise le',
              value: Formatters.dateLong(certificate.issuedOn),
            ),
            KeyValueRow(
              label: 'Échéance',
              value: expiresOn == null
                  ? 'Sans échéance'
                  : Formatters.dateLong(expiresOn),
              tone: certificate.state == CertificateState.valid
                  ? null
                  : certificate.state.tone,
            ),
            if (expiresOn != null)
              KeyValueRow(
                label: 'Reste',
                value: ExpiryText.remaining(
                  ExpiryText.daysUntil(expiresOn, today),
                ),
              ),
          ],
        ),
        if (certificate.values.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Caractéristiques'),
          RuledFacts(
            children: [
              for (final entry in certificate.values.entries)
                KeyValueRow(
                  label: CertificateFieldLabels.of(entry.key),
                  value: _text(entry.value),
                ),
            ],
          ),
        ],
      ],
    );
  }

  static String _text(Object? value) => switch (value) {
    true => 'Oui',
    false => 'Non',
    final int number => NumberFormat.decimalPattern(
      Formatters.locale,
    ).format(number),
    null => '—',
    _ => '$value',
  };
}

class const _SubjectRow({
  required final CertificateSubject subject,
  required final VoidCallback? onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = Theme.of(context).textTheme.labelMedium;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              'Objet',
              style: style?.copyWith(
                fontWeight: FontWeight.w400,
                color: p.textMuted,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SubjectLabel(
                    subject: subject,
                    withDetail: true,
                    style: style?.copyWith(
                      color: onOpen == null ? null : p.link,
                    ),
                  ),
                ),
                if (onOpen != null)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppSpacing.icon,
                    color: p.link,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (onOpen == null) return row;
    return InkWell(onTap: onOpen, child: row);
  }
}
