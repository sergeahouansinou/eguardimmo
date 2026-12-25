import 'package:flutter/material.dart';

import '../../../../../core/theme/brightness.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_style.dart';
import 'create_atoms.dart';

/// Barre de progression en quatre segments et ligne « Étape n sur 4 ».
class const CreateSteps({
  super.key,
  required final int step,
  required final List<String> names,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Étape ${step + 1} sur ${names.length} : ${names[step]}',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Row(
          spacing: 4,
          children: [
            for (var i = 0; i < names.length; i++)
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: i <= step ? KitColors.accent : KitColors.frame,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: const SizedBox(height: 4),
                ),
              ),
          ],
        ),
        Text.rich(
          TextSpan(
            style: KitText.sub,
            children: [
              const TextSpan(text: 'Étape '),
              TextSpan(
                text: '${step + 1}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              TextSpan(text: ' sur ${names.length} · '),
              TextSpan(
                text: names[step],
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: KitColors.text,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Pied des étapes suivantes : capsule de verre, bouton principal pleine
/// largeur et lien « Retour » souligné en dessous.
class const CreateDock({
  super.key,
  required final String primaryLabel,
  required final VoidCallback? onPrimary,
  required final VoidCallback onBack,
  final bool busy = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: EgBrightness.pick(
        const Color(0xE6FFFFFF),
        const Color(0xE61F1F1F),
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: EgBrightness.pick(
          const Color(0x1F14202A),
          const Color(0x1FFFFFFF),
        ),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitButton(
            label: primaryLabel,
            onPressed: onPrimary,
            busy: busy,
            expanded: true,
          ),
          Center(
            child: CreateLink(
              label: 'Retour',
              onTap: busy ? null : onBack,
              style: KitText.link.copyWith(fontSize: 13, height: 18 / 13),
            ),
          ),
        ],
      ),
    ),
  );
}
