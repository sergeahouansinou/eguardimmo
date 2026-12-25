import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/brightness.dart';
import '../../../sebook/widgets/home/home_style.dart';
import '../../shared/planche/planche.dart';
import '../../viewmodels/agency_access_viewmodels.dart';

/// Droit d'écriture sur les fournisseurs et leurs contrats (module
/// maintenance) ; le serveur refuse de toute façon ce qui n'est pas permis.
bool canWriteSuppliers(BuildContext context) =>
    context.watch<AgencyAccessViewModel>().state.dataOrNull?.maintenanceWrite ??
    false;

/// Message bref des fiches : la maquette peint chaque confirmation dans la
/// couleur de l'action (nuit pour une suspension ou une résiliation, accent
/// sinon).
void showSupplierToast(BuildContext context, String message, {Color? color}) {
  color ??= PlancheColors.accent;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1800),
        closeIconColor: EgBrightness.pick(null, Colors.white),
        backgroundColor: EgBrightness.fill(color),
        elevation: 8,
        margin: const EdgeInsets.fromLTRB(26, 0, 26, 92),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          spacing: 8,
          children: [
            const Icon(HomeIcons.toastCheck, size: 20, color: Colors.white),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Issue d'une écriture : confirmation colorée en cas de succès, refus du
/// serveur en rouge.
void reportSupplierWrite(
  BuildContext context,
  WriteResult result,
  String success, {
  Color? color,
}) {
  color ??= PlancheColors.accent;
  if (!context.mounted) return;
  switch (result) {
    case WriteDone():
      showSupplierToast(context, success, color: color);
    case WriteRefused(:final message):
      showPlancheToast(context, message, error: true);
    case WriteIgnored():
      break;
  }
}

/// Boîte de confirmation (`.dlg`) des fiches : seule l'icône prend la couleur
/// de l'action, le titre reste dans la couleur du texte ; actions texte
/// « Annuler » discret et confirmation colorée.
Future<bool> confirmSupplierAction(
  BuildContext context, {
  required IconData icon,
  required Color color,
  required String title,
  required String message,
  required String confirmLabel,
  Color? confirmColor,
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
            color: PlancheColors.card,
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
                  Icon(icon, size: 23, color: color),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          height: 24 / 18,
                          fontWeight: FontWeight.w600,
                          color: PlancheColors.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                message,
                style: TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  color: PlancheColors.text2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 4,
                  children: [
                    PlancheTextButton(
                      label: 'Annuler',
                      neutral: true,
                      onPressed: () => Navigator.of(dialog).pop(false),
                    ),
                    PlancheTextButton(
                      label: confirmLabel,
                      color: confirmColor ?? color,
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
  return confirmed ?? false;
}
