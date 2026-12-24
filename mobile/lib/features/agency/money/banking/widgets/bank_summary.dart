import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../org_ui/ag_reg.dart';
import '../../../org_ui/ag_style.dart';
import '../models/bank_reconciliation.dart';

/// Deux compteurs côte à côte (`.kg`) : mouvements à pointer, suggestions prêtes.
class const BankKpis({
  super.key,
  required final int toMatch,
  required final int suggestions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AgC.line,
        borderRadius: BorderRadius.circular(AgLayout.radius),
        border: Border.all(color: AgC.box),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius - 1),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 1,
            children: [
              Expanded(
                child: _Kpi(
                  label: 'À pointer',
                  value: toMatch,
                  color: AgC.warn,
                ),
              ),
              Expanded(
                child: _Kpi(
                  label: 'Suggestions prêtes',
                  value: suggestions,
                  color: AgC.ok,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Kpi({
  required final String label,
  required final int value,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label : $value',
      excludeSemantics: true,
      child: ColoredBox(
        color: AgC.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w500,
                  color: AgC.muted,
                ),
              ),
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 20,
                  height: 28 / 20,
                  fontWeight: FontWeight.w600,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bandeau du rapprochement mensuel en brouillon (`.card.bar.wa`) ; sans
/// brouillon il mène à la liste des rapprochements.
class const ReconciliationBanner({
  super.key,
  required final BankReconciliation? draft,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static const _warning = IconData(0xf660, fontFamily: 'AuthIcons');

  @override
  Widget build(BuildContext context) {
    final draft = this.draft;
    final title = draft == null
        ? 'Rapprochements mensuels'
        : 'Rapprochement de ${Formatters.monthYear(draft.asOf).toLowerCase()}';
    final subtitle = draft == null
        ? 'Aucun brouillon en cours'
        : 'Brouillon · écart non expliqué ${draft.unexplainedDifference.text}';
    return Semantics(
      button: true,
      label: '$title, $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(AgLayout.radius),
        onTap: onTap,
        child: Ink(
          decoration: agFrame(),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 10,
            children: [
              Icon(
                draft == null ? AgIcons.info : _warning,
                size: 22,
                color: draft == null ? AgC.muted : AgC.warn,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AgText.title),
                    Text(subtitle, style: AgText.caption),
                  ],
                ),
              ),
              const Icon(AgIcons.chevronRight, size: 16, color: AgC.muted),
            ],
          ),
        ),
      ),
    );
  }
}
