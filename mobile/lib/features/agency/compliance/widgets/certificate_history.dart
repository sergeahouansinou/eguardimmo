import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/timeline.dart';
import '../models/certificate.dart';

/// Chaîne de remplacement, de la version la plus récente à la plus ancienne.
class const CertificateHistory({
  super.key,
  required final List<Certificate> history,
  required final String currentId,
  required final ValueChanged<Certificate> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final others = [
      for (final version in history)
        if (version.id != currentId) version,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          title: history.length > 1
              ? 'Versions (${history.length})'
              : 'Versions',
        ),
        Timeline(
          entries: [
            for (final version in history)
              TimelineEntry(
                title: version.reference ?? 'Sans référence',
                trailing: version.state.label,
                tone: version.state.tone,
                meta: [
                  'Émise le ${Formatters.dateLong(version.issuedOn)}',
                  if (version.expiresOn case final end?)
                    'échéance ${Formatters.dateLong(end)}',
                ].join(' · '),
                body: switch ((version.id == currentId, version.replacesId)) {
                  (true, _) => 'Version affichée',
                  (_, null) => 'Première version',
                  _ => null,
                },
              ),
          ],
        ),
        if (history.length == 1)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.md),
            child: Text('Cette pièce n’a jamais été renouvelée.'),
          ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              for (final version in others)
                TextButton(
                  onPressed: () => onOpen(version),
                  child: Text(
                    'Ouvrir la version du ${Formatters.dateLong(version.issuedOn)}',
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
