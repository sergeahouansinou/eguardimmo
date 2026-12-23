import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

/// Case d'accord : la ligne entière bascule la case.
class const SignatureAgreement({
  super.key,
  required final bool agreed,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  static const text =
      'Je certifie avoir lu le bail et j’accepte de le signer électroniquement. La date de signature est enregistrée.';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      checked: agreed,
      label: text,
      excludeSemantics: true,
      onTap: onToggle,
      child: PlancheTappable(
        onTap: onToggle,
        minWidth: 0,
        fill: true,
        focusRadius: 8,
        builder: (context, pressed) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              IgnorePointer(
                child: PlancheCheck(
                  value: agreed,
                  onChanged: (_) {},
                  label: text,
                ),
              ),
              Expanded(
                child: Text(
                  text,
                  style: PlancheText.body.copyWith(
                    fontSize: 12,
                    height: 16 / 12,
                    color: PlancheColors.text2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
