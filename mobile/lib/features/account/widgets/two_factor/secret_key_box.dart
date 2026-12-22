import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Clé de configuration `.key` : 15/20 gras, centrée sur fond teinté.
class const SecretKeyBox({super.key, required final String secret})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Clé de configuration',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: PlancheColors.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          secret,
          textAlign: TextAlign.center,
          style: PlancheText.t1.copyWith(
            fontSize: 15,
            height: 20 / 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
