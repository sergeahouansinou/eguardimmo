import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/certificate.dart';
import '../models/expiry_text.dart';
import 'subject_label.dart';

/// Ligne des modes « liste » et « cartes » : type et état, référence et
/// émetteur, objet concerné, échéance.
class const CertificateRow({
  super.key,
  required final Certificate certificate,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final today = context.read<AppClock>().now();
    final detail = [
      ?certificate.reference,
      ?certificate.issuer?.name,
    ].join(' · ');
    return InfoCard(
      onTap: onTap,
      semanticLabel: '${certificate.type.label}, ${certificate.state.label}',
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        certificate.type.label,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StatusPill(
                      label: certificate.state.label,
                      tone: certificate.state.tone,
                    ),
                  ],
                ),
                if (detail.isNotEmpty) Text(detail, style: muted),
                SubjectLabel(subject: certificate.subject),
                Text(
                  ExpiryText.of(certificate, today),
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            Icons.chevron_right_rounded,
            size: AppSpacing.icon,
            color: context.palette.textMuted,
          ),
        ],
      ),
    );
  }
}

class const CertificateCompactRow({
  super.key,
  required final Certificate certificate,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final today = context.read<AppClock>().now();
    return CompactRow(
      title: certificate.type.label,
      subtitle: [
        certificate.reference ?? certificate.subject.kind.label,
        ExpiryText.of(certificate, today),
      ].join(' · '),
      trailing: certificate.state.label,
      trailingColor: certificate.state.tone.color(context.palette),
      onTap: onTap,
    );
  }
}
