import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/attestation.dart';

typedef AttestationAction = Future<void> Function(Attestation attestation);

String attestationSubtitle(Attestation attestation) => [
  attestation.leaseReference,
  if (attestation.scope.isNotEmpty) attestation.scope,
  if (attestation.tenants.isNotEmpty)
    attestation.tenants.map((tenant) => tenant.name).join(', '),
].join(' · ');

class const AttestationHistory({
  super.key,
  required final List<Attestation> attestations,
  required final AttestationAction onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (attestations.isEmpty) {
      return const InlineHint('Aucune attestation émise pour le moment.');
    }
    return RuledGroup(
      children: [
        for (final attestation in attestations)
          RegisterRow(
            title: attestation.number,
            subtitle: attestationSubtitle(attestation),
            amount: attestation.totals?.total.text,
            status: StatusPill(
              label: attestation.type.label,
              tone: PillTone.neutral,
            ),
            note: Formatters.dateLong(attestation.issuedAt.toLocal()),
            onTap: () => onOpen(attestation),
          ),
      ],
    );
  }
}

class const InlineHint(final String message, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
  );
}

class const IssuedAttestationCard({
  super.key,
  required final Attestation attestation,
  required final AttestationAction onOpen,
  required final AttestationAction onShare,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      RegisterRow(
        title: '${attestation.number} émise',
        subtitle: attestationSubtitle(attestation),
        amount: attestation.totals?.total.text,
        status: const StatusPill(label: 'Émise', tone: PillTone.success),
      ),
      ActionRow(
        alignment: WrapAlignment.start,
        children: [
          TextButton(
            onPressed: () => onOpen(attestation),
            child: const Text('Voir le PDF'),
          ),
          TextButton(
            onPressed: () => onShare(attestation),
            child: const Text('Partager'),
          ),
        ],
      ),
    ],
  );
}
