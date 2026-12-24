import 'package:flutter/material.dart';

import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_meter.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/usage_comparison.dart';

/// Section « Utilisation et limites » : formule comparée, une jauge par
/// quota, puis la synthèse des dépassements.
class const UsageCard({
  super.key,
  required final List<ComparedPlan> options,
  required final ComparedPlan compared,
  required final List<UsageRow> rows,
  required final ValueChanged<String> onCompare,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final over = UsageComparison.overCount(rows);
    return AgCard(
      framed: true,
      gap: 6,
      children: [
        if (options.length > 1)
          AgSegments<String>(
            semanticLabel: 'Formule comparée',
            options: [for (final plan in options) (plan.code, plan.name)],
            selected: compared.code,
            onSelected: onCompare,
          ),
        for (final row in rows) _Row(row: row),
        AgNote(
          icon: over > 0 ? AgIcons.warning : AgIcons.toastCheck,
          color: over > 0 ? AgC.error : AgC.ok,
          text: over > 0
              ? '$over ${over > 1 ? 'limites dépassées' : 'limite dépassée'} '
                    'avec ${compared.name} : les créations sont bloquées, vos '
                    'données restent consultables et exportables.'
              : 'Toutes les limites de ${compared.name} sont respectées.',
        ),
      ],
    );
  }
}

class const _Row({required final UsageRow row}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tone = row.over
        ? AgTone.error
        : row.warning
        ? AgTone.warn
        : AgTone.accent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(child: Text(row.label, style: AgText.caption)),
              Flexible(
                child: Text(
                  row.value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                    color: row.over ? AgC.error : AgC.text,
                  ),
                ),
              ),
            ],
          ),
          if (row.hasBar)
            AgMeter(
              ratio: row.percent / 100,
              tone: tone,
              semanticLabel: '${row.label} : ${row.percent} % utilisé',
            ),
        ],
      ),
    );
  }
}
