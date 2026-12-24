import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/utils/formatters.dart';
import '../../../common/models/charges_enums.dart';
import '../../models/statement.dart';
import '../shared/regularization_icons.dart';

enum _Tone() {
  ok,
  warning,
  info,
  muted,
}

class const _Line(final IconData icon, final _Tone tone, final String text);

List<_Line> _lines(Statement statement) {
  final summary = statement.summary;
  final settlement = summary.settlement;
  final issuedAt = summary.issuedAt;
  final notBefore = summary.notBefore;
  return [
    switch (summary.status) {
      StatementStatus.issued => _Line(
        RegIcons.checkCircle,
        _Tone.ok,
        issuedAt == null
            ? 'Décompte émis'
            : 'Décompte émis le ${Formatters.dateLong(issuedAt)}',
      ),
      StatementStatus.failed => const _Line(
        RegIcons.warning,
        _Tone.warning,
        'Émission à reprendre',
      ),
      _ => const _Line(
        RegIcons.ring,
        _Tone.muted,
        'Aperçu du décompte, pas encore émis',
      ),
    },
    if (settlement == StatementSettlement.standaloneInstallment)
      _Line(
        RegIcons.clock,
        _Tone.warning,
        notBefore == null
            ? 'Échéance séparée générée'
            : 'Échéance séparée générée, exigible dès le ${Formatters.dateLong(notBefore)}',
      )
    else if (settlement == StatementSettlement.nextInstallments)
      _Line(
        RegIcons.clock,
        _Tone.warning,
        notBefore == null
            ? settlement!.label
            : '${settlement!.label}, dès le ${Formatters.dateLong(notBefore)}',
      )
    else if (settlement == StatementSettlement.credit)
      _Line(RegIcons.checkCircle, _Tone.ok, settlement!.label),
    if (summary.suggestedMonthlyProvision.minor > 0)
      _Line(
        RegIcons.suggestion,
        _Tone.ok,
        'Nouvelle provision suggérée : ${summary.suggestedMonthlyProvision.text} par mois',
      ),
    if (summary.status == StatementStatus.issued)
      _Line(
        RegIcons.bell,
        _Tone.ok,
        issuedAt == null
            ? 'Locataire notifié'
            : 'Locataire notifié le ${Formatters.dateLong(issuedAt)}',
      )
    else
      const _Line(RegIcons.bellOff, _Tone.muted, 'Locataire non notifié'),
    if (statement.plan != null || settlement == StatementSettlement.plan12)
      const _Line(
        RegIcons.calendar,
        _Tone.info,
        'Plan en 12 mensualités enregistré',
      ),
  ];
}

/// Bloc « Statut » : une ligne par étape connue du décompte.
class const StatementStatusCard({super.key, required final Statement statement})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text('Statut', style: theme.textTheme.titleSmall),
        ),
        for (final line in _lines(statement))
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  line.icon,
                  size: 14,
                  color: switch (line.tone) {
                    _Tone.ok => p.primary,
                    _Tone.warning => p.onWarningSoft,
                    _Tone.info => p.link,
                    _Tone.muted => p.textMuted,
                  },
                ),
              ),
              Expanded(
                child: Text(
                  line.text,
                  style: theme.textTheme.bodySmall?.copyWith(color: p.text),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
