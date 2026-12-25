import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';

/// Dialogue de la maquette : titre avec icône, texte, deux actions texte
/// soulignées alignées à droite.
Future<bool> showLotDialog(
  BuildContext context, {
  required String title,
  required IconData icon,
  required String confirmLabel,
  String cancelLabel = 'Annuler',
  Color? tone,
  bool destructive = false,
  String? message,
  Widget? body,
  String Function()? confirmLabelOf,
  Listenable? repaintOn,
}) async {
  tone ??= AgColors.text;
  final result = await showDialog<bool>(
    context: context,
    barrierColor: AgColors.veil,
    builder: (dialogContext) => Dialog(
      backgroundColor: AgColors.card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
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
                Icon(icon, size: 23, color: tone),
                Expanded(
                  child: Text(
                    title,
                    style: AgText.of(
                      18,
                      24,
                      weight: FontWeight.w600,
                      color: tone,
                    ),
                  ),
                ),
              ],
            ),
            if (message != null)
              Text(message, style: AgText.of(13, 18, color: AgColors.text2)),
            ?body,
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                _DialogAction(
                  label: cancelLabel,
                  color: AgColors.text2,
                  onTap: () => Navigator.of(dialogContext).pop(false),
                ),
                ListenableBuilder(
                  listenable: repaintOn ?? Listenable.merge(const []),
                  builder: (_, _) => _DialogAction(
                    label: confirmLabelOf?.call() ?? confirmLabel,
                    color: destructive ? AgColors.error : AgColors.accentDark,
                    onTap: () => Navigator.of(dialogContext).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

class const _DialogAction({
  required final String label,
  required final Color color,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: AgText.of(
                14,
                20,
                weight: FontWeight.w500,
                color: color,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
