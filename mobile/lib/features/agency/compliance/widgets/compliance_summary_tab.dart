import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/certificate.dart';
import '../models/certificate_state.dart';
import '../models/compliance_overview.dart';
import '../models/expiry_text.dart';
import 'certificate_rows.dart';

/// Tableau de conformité : couverture par état, obligations de l'agence,
/// prochaine échéance et alertes. Chaque ligne s'ouvre.
class const ComplianceSummaryTab({
  super.key,
  required final ComplianceOverview overview,
  required final String organization,
  required final bool canWrite,
  required final ValueChanged<CertificateState> onFilterState,
  required final ValueChanged<Certificate> onOpen,
  required final ValueChanged<ExpectedPiece> onCreate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = overview.summary;
    final today = context.read<AppClock>().now();
    final expected = overview.expectedPieces(organization);
    final next = summary.nextExpiry;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        const SectionLabel(title: 'Vue d’ensemble'),
        RuledGroup(
          children: [
            for (final state in CertificateState.values)
              _CountRow(
                label: switch (state) {
                  CertificateState.valid => 'Valides',
                  CertificateState.toRenew => 'À renouveler',
                  CertificateState.expired => 'Échues',
                },
                count: switch (state) {
                  CertificateState.valid => summary.valid,
                  CertificateState.toRenew => summary.toRenew,
                  CertificateState.expired => summary.expired,
                },
                tone: state.tone,
                onTap: () => onFilterState(state),
              ),
            _FactRow(
              label: 'Justificatifs joints',
              value: '${summary.withFile} sur ${summary.total}',
              tone: summary.withoutFile > 0 ? PillTone.warning : null,
            ),
          ],
        ),
        if (summary.total == 0) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Aucune pièce n’est encore suivie.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.palette.textMuted),
          ),
        ],
        if (expected.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Obligations de l’agence'),
          RuledGroup(
            children: [
              for (final piece in expected)
                _ExpectedRow(
                  piece: piece,
                  today: today,
                  onTap: switch (piece.certificate) {
                    final certificate? => () => onOpen(certificate),
                    null when canWrite => () => onCreate(piece),
                    null => null,
                  },
                ),
            ],
          ),
        ],
        if (next != null) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Prochaine échéance'),
          RuledGroup(
            children: [
              CertificateRow(
                certificate: next.certificate,
                onTap: () => onOpen(next.certificate),
              ),
            ],
          ),
        ],
        if (summary.alerts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Alertes'),
          RuledGroup(
            children: [
              for (final alert in summary.alerts)
                CertificateRow(certificate: alert, onTap: () => onOpen(alert)),
            ],
          ),
        ] else if (summary.total > 0) ...[
          const SizedBox(height: AppSpacing.section),
          Text(
            'Aucune alerte : aucune pièce n’est échue ou à renouveler.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.palette.textMuted),
          ),
        ],
      ],
    );
  }
}

class const _CountRow({
  required final String label,
  required final int count,
  required final PillTone tone,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$label : $count',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.control),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
                Text(
                  '$count',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tone.color(context.palette),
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
          ),
        ),
      ),
    );
  }
}

class const _FactRow({
  required final String label,
  required final String value,
  final PillTone? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.control),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: MergeSemantics(
          child: Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
              Text(
                value,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: tone?.color(context.palette),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _ExpectedRow({
  required final ExpectedPiece piece,
  required final DateTime today,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final certificate = piece.certificate;
    final detail = certificate == null
        ? 'Aucune pièce valable'
        : ExpiryText.of(certificate, today);
    return Semantics(
      button: onTap != null,
      label: '${piece.type.label} : ${piece.coverage.label}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.control),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xxs,
                    children: [
                      Text(piece.type.label, style: theme.textTheme.labelLarge),
                      Text(
                        detail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusPill(
                  label: piece.coverage.label,
                  tone: piece.coverage.tone,
                ),
                if (onTap != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppSpacing.icon,
                    color: context.palette.textMuted,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
