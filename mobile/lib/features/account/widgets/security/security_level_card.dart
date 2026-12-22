import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/security_level.dart';

/// Carte « niveau de protection » de la maquette 43 : titre, barre `.pg` et
/// les quatre mesures `.ms`.
class const SecurityLevelCard({super.key, required final SecurityLevel level})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final total = level.measures.length;
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 12,
            children: [
              PlancheIconTile(
                icon: PlancheIcons.shieldFill,
                tone: level.protectedAccount
                    ? PlancheTone.info
                    : PlancheTone.warning,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(level.title, style: PlancheText.t1),
                    Text(
                      '${level.score} mesures de protection actives sur $total',
                      style: PlancheText.t2,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Semantics(
            container: true,
            label: '${level.score} mesures actives sur $total',
            excludeSemantics: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0xFFE3F1F5)),
                    ),
                    FractionallySizedBox(
                      widthFactor: level.fraction,
                      child: const ColoredBox(color: PlancheColors.accent),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final measure in level.measures)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    measure.ok
                        ? PlancheIcons.checkmarkCircleFill
                        : PlancheIcons.exclamationmarkCircleFill,
                    size: 16,
                    color: measure.ok
                        ? PlancheColors.accent
                        : PlancheColors.warning,
                  ),
                ),
                Expanded(
                  child: Text(
                    measure.label,
                    style: PlancheText.t2.copyWith(color: PlancheColors.text2),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
