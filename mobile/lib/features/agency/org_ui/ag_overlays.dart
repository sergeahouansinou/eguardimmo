import 'package:flutter/material.dart';

import '../../sebook/widgets/home/home_sheet.dart';
import '../../sebook/widgets/home/home_toast.dart';
import 'ag_buttons.dart';
import 'ag_style.dart';

/// Feuille basse des planches (coins hauts à 16, poignée, voile à 40 %).
Future<T?> showAgSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxHeightFactor = .9,
}) => showHomeSheet<T>(
  context,
  builder: builder,
  maxHeightFactor: maxHeightFactor,
);

/// Message bref en bas d'écran (bandeau nuit, rouge pour un avertissement).
void agToast(BuildContext context, String message, {bool warning = false}) =>
    showHomeToast(context, message, warning: warning);

/// Titre d'une feuille d'actions (`.sheet .sh`).
class const AgSheetTitle({super.key, required final String title})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 6),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          height: 24 / 17,
          fontWeight: FontWeight.w600,
          color: AgC.text,
        ),
      ),
    ),
  );
}

/// Titre de feuille avec sous-titre et bouton de fermeture.
class const AgSheetHeader({
  super.key,
  required final String title,
  final String? subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 4, 4),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 24 / 18,
                    fontWeight: FontWeight.w800,
                    color: AgC.text,
                  ),
                ),
              ),
              if (subtitle != null) Text(subtitle!, style: AgText.caption),
            ],
          ),
        ),
        AgIconButton(
          icon: AgIcons.close,
          label: 'Fermer',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    ),
  );
}

/// Ligne d'une feuille d'actions (`.so`) : icône, libellé, coche facultative.
class const AgSheetOption({
  super.key,
  required final String label,
  required final VoidCallback onTap,
  final IconData? icon,
  final String? description,
  final bool selected = false,
  final bool danger = false,
  final bool checkable = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = danger ? AgC.error : AgC.text;
    return Semantics(
      button: true,
      selected: checkable ? selected : null,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          color: selected ? const Color(0x0F1A6F84) : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            spacing: 12,
            children: [
              if (icon != null)
                Icon(icon, size: 20, color: danger ? AgC.error : AgC.muted),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        height: 20 / 15,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selected ? AgC.accentDark : color,
                      ),
                    ),
                    if (description != null)
                      Text(description!, style: AgText.tiny),
                  ],
                ),
              ),
              if (checkable)
                Opacity(
                  opacity: selected ? 1 : 0,
                  child: const Icon(AgIcons.check, size: 20, color: AgC.accent),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialogue de confirmation centré (`.dlg`) ; renvoie vrai si confirmé.
Future<bool> showAgConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Non, annuler',
  bool danger = false,
  IconData icon = AgIcons.warning,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: AgC.scrim,
    builder: (context) => Dialog(
      backgroundColor: AgC.white,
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
                Icon(icon, size: 23, color: danger ? AgC.error : AgC.text),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        height: 24 / 18,
                        fontWeight: FontWeight.w600,
                        color: danger ? AgC.error : AgC.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Text(message, style: AgText.body),
            const SizedBox(height: 0),
            AgTextButton(
              label: cancelLabel,
              expanded: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            AgButton(
              label: confirmLabel,
              danger: danger,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}
