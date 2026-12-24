import 'package:flutter/material.dart';

import '../../kit/kit_buttons.dart';
import '../../kit/kit_style.dart';

/// Boîte de confirmation centrée de la maquette (.dlg) : titre à icône rouge,
/// texte, puis « Annuler » et l'action en rouge.
Future<bool> showTenantConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x6614202A),
    builder: (dialog) => Dialog(
      backgroundColor: KitColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: title,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Row(
                spacing: 8,
                children: [
                  const ExcludeSemantics(
                    child: Icon(
                      KitIcons.warning,
                      size: 23,
                      color: KitColors.error,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        height: 24 / 18,
                        fontWeight: FontWeight.w600,
                        color: KitColors.text,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  color: KitColors.text2,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 4,
                  children: [
                    KitTextButton(
                      label: 'Annuler',
                      onPressed: () => Navigator.of(dialog).pop(false),
                    ),
                    KitTextButton(
                      label: confirmLabel,
                      color: KitColors.error,
                      onPressed: () => Navigator.of(dialog).pop(true),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return answer ?? false;
}
