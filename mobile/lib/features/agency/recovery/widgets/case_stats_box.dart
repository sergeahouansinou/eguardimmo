import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/case_summary.dart';
import 'framed.dart';
import 'recovery_style.dart';

class const _Stat(
  final String label,
  final String value,
  final BadgeTone? tone,
) {}

/// Six chiffres du recouvrement en cours, sur trois colonnes (deux ou une
/// seule quand le texte est agrandi).
class const CaseStatsBox({super.key, required final CaseOverview overview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    final columns = scale >= 1.8 ? 1 : (scale >= 1.35 ? 2 : 3);
    final stats = [
      _Stat('Ouverts', '${overview.open}', BadgeTone.ok),
      _Stat('Dû en dossier', overview.due?.text ?? '—', BadgeTone.warn),
      _Stat('Plans d’apurement', '${overview.plans}', null),
      _Stat('Mises en demeure', '${overview.notices}', BadgeTone.warn),
      _Stat('Contentieux', '${overview.litigations}', BadgeTone.danger),
      _Stat(
        'Âge moyen',
        overview.averageDays == null ? '—' : '${overview.averageDays} j',
        BadgeTone.mute,
      ),
    ];
    final rows = [
      for (var i = 0; i < stats.length; i += columns)
        stats.sublist(i, (i + columns).clamp(0, stats.length)),
    ];
    final theme = Theme.of(context);
    return FramedBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final row in rows)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < columns; i++) ...[
                    if (i > 0)
                      VerticalDivider(width: 1, thickness: 1, color: p.border),
                    Expanded(
                      child: i < row.length
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: 10,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row[i].label,
                                    style: RecoveryText.faint(context),
                                  ),
                                  Text(
                                    row[i].value,
                                    style: RecoveryText.figures(
                                      theme.textTheme.titleMedium!.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: row[i].tone?.color(p),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
