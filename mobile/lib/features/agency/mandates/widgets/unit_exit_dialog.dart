import 'package:flutter/material.dart';

import '../../kit/kit_buttons.dart';
import '../../kit/kit_style.dart';
import 'mandate_icons.dart';

/// « Sortir du mandat » (.dlg) : boîte centrée, deux boutons empilés.
Future<bool> showUnitExitDialog(
  BuildContext context, {
  required String name,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x6614202A),
    useRootNavigator: true,
    builder: (dialogContext) => Dialog(
      backgroundColor: KitColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Semantics(
              header: true,
              child: const Row(
                spacing: 8,
                children: [
                  Icon(MandateIcons.alert, size: 23, color: KitColors.error),
                  Expanded(
                    child: Text(
                      'Sortir du mandat',
                      style: TextStyle(
                        fontSize: 18,
                        height: 24 / 18,
                        fontWeight: FontWeight.w600,
                        color: KitColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$name ne sera plus géré par l’agence à compter d’aujourd’hui. Les baux en cours restent consultables.',
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: KitColors.text,
              ),
            ),
            const SizedBox(height: 0),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  KitTextButton(
                    label: 'Non, garder',
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                  KitButton(
                    label: 'Sortir le logement',
                    danger: true,
                    expanded: true,
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return answer ?? false;
}
