import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_style.dart';

/// Dialogue « Passez au plan supérieur » quand le serveur refuse l'invitation
/// faute de place dans la formule.
Future<void> showPlanLimitDialog(BuildContext context, {int? seatLimit}) {
  final navigator = Navigator.of(context);
  return showDialog<void>(
    context: context,
    barrierColor: AgC.scrim,
    builder: (dialog) => Dialog(
      backgroundColor: AgC.white,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Row(
              spacing: 8,
              children: [
                const Icon(AgIcons.info, size: 23, color: AgC.warn),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text(
                      'Passez au plan supérieur',
                      style: TextStyle(
                        fontSize: 18,
                        height: 24 / 18,
                        fontWeight: FontWeight.w600,
                        color: AgC.warn,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Limite de votre plan atteinte. ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: seatLimit == null
                        ? 'Votre formule ne permet pas d’ajouter d’autres '
                              'collaborateurs. '
                        : 'Votre formule permet jusqu’à $seatLimit '
                              'utilisateurs. ',
                  ),
                  const TextSpan(
                    text:
                        'Passez à un plan supérieur pour inviter d’autres '
                        'collaborateurs. Vos données restent consultables et '
                        'exportables.',
                  ),
                ],
              ),
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: AgC.text,
              ),
            ),
            const SizedBox(height: 0),
            AgButton(
              label: 'Voir les formules',
              onPressed: () {
                Navigator.of(dialog).pop();
                navigator.pushNamed<Object?>(RouteName.agencySubscription);
              },
            ),
            AgTextButton(
              label: 'Plus tard',
              expanded: true,
              onPressed: () => Navigator.of(dialog).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}
