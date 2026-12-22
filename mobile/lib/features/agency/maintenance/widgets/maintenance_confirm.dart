import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Dialogue « Confirmation » des fiches de maintenance : le titre et le bouton
/// plein prennent la couleur de l'action demandée.
Future<bool> confirmMaintenance(
  BuildContext context, {
  required String message,
  required Color color,
}) async {
  final confirmed = await showPlancheDialog<bool>(
    context,
    builder: (dialog) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          decoration: BoxDecoration(
            color: PlancheColors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(
                spacing: 8,
                children: [
                  Icon(PlancheIcons.warning, size: 23, color: color),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Confirmation',
                        style: TextStyle(
                          fontSize: 18,
                          height: 24 / 18,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  color: PlancheColors.text2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: PlancheOutlineButton(
                        label: 'Annuler',
                        color: PlancheColors.text2,
                        onPressed: () => Navigator.of(dialog).pop(false),
                      ),
                    ),
                    Expanded(
                      child: PlancheButton(
                        label: 'Oui, continuer',
                        color: color,
                        onPressed: () => Navigator.of(dialog).pop(true),
                      ),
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
  return confirmed ?? false;
}
