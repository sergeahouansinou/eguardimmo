import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../pro_colors.dart';

/// En-tête `.hero` : pastille PRO, logo, titre et accroche.
class const ProHero({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const PlancheBadge(
            label: 'PRO',
            icon: PlancheIcons.starFill,
            overlay: true,
          ),
          ExcludeSemantics(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0x2EFFFFFF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                PlancheIcons.briefcaseFill,
                size: 28,
                color: PlancheColors.onAccent,
              ),
            ),
          ),
          Semantics(
            header: true,
            child: const Text(
              'Passez au niveau Pro',
              style: TextStyle(
                fontSize: 24,
                height: 30 / 24,
                fontWeight: FontWeight.w600,
                color: PlancheColors.onAccent,
              ),
            ),
          ),
          const Text(
            'Gérez votre agence immobilière en toute simplicité et gagnez la confiance de milliers de clients.',
            style: TextStyle(
              fontSize: 14,
              height: 20 / 14,
              color: ProColors.onDeepText,
            ),
          ),
        ],
      ),
    );
  }
}
