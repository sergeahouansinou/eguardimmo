import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// En-tête d'étape `.hd2` : « Étape N sur 5 », titre et sous-titre.
class const WizardHeader({
  super.key,
  required final int step,
  required final int total,
  required final String title,
  required final String subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Étape $step sur $total', style: PlancheText.t3),
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                height: 26 / 20,
                fontWeight: FontWeight.w600,
                color: PlancheColors.text,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                color: PlancheColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
