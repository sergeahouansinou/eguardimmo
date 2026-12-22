import 'package:flutter/material.dart';

import 'planche_icons.dart';
import 'planche_style.dart';
import 'planche_text_button.dart';

/// Dialogue `.dlg` : blanc, rayon 16, marges 24/24/16, titre de 18/24 avec
/// icône facultative, voile à 40 %. `actions` sont des boutons texte alignés à
/// droite ; ils referment le dialogue avec `Navigator.pop`.
Future<T?> showPlancheDialog<T>(
  BuildContext context, {
  required String title,
  required List<Widget> actions,
  String? message,
  Widget? content,
  IconData? icon,
  PlancheTone iconTone = PlancheTone.warning,
  bool barrierDismissible = true,
}) => showDialog<T>(
  context: context,
  useRootNavigator: true,
  barrierDismissible: barrierDismissible,
  barrierColor: PlancheColors.scrim,
  builder: (dialog) => _PlancheDialog(
    title: title,
    message: message,
    content: content,
    icon: icon,
    iconTone: iconTone,
    actions: actions,
  ),
);

/// Confirmation oui/non : renvoie vrai si l'utilisateur confirme. `danger`
/// teinte l'action de confirmation en rouge (déconnexion, suppression).
Future<bool> showPlancheConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Non',
  IconData? icon = PlancheIcons.exclamationmarkTriangleFill,
  bool danger = true,
}) async {
  final confirmed = await showPlancheDialog<bool>(
    context,
    title: title,
    message: message,
    icon: icon,
    actions: [
      Builder(
        builder: (dialog) => PlancheTextButton(
          label: cancelLabel,
          tone: PlancheTextTone.neutral,
          onPressed: () => Navigator.of(dialog).pop(false),
        ),
      ),
      Builder(
        builder: (dialog) => PlancheTextButton(
          label: confirmLabel,
          tone: danger ? PlancheTextTone.danger : PlancheTextTone.accent,
          onPressed: () => Navigator.of(dialog).pop(true),
        ),
      ),
    ],
  );
  return confirmed ?? false;
}

class const _PlancheDialog({
  required final String title,
  required final String? message,
  required final Widget? content,
  required final IconData? icon,
  required final PlancheTone iconTone,
  required final List<Widget> actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final glyph = icon;
    final text = message;
    final body = content;
    return Dialog(
      backgroundColor: PlancheColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          label: title,
          explicitChildNodes: true,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    if (glyph != null)
                      ExcludeSemantics(
                        child: Icon(glyph, size: 23, color: iconTone.color),
                      ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(title, style: PlancheText.dialogTitle),
                      ),
                    ),
                  ],
                ),
                if (text != null) Text(text, style: PlancheText.body),
                ?body,
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: actions,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
