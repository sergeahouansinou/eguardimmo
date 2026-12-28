import 'package:flutter/material.dart';

import '../../../sebook/widgets/home/home_toast.dart';
import 'planche_badge.dart';
import 'planche_buttons.dart';
import 'planche_icons.dart';
import 'planche_style.dart';

/// Message bref (`.toast`) : bandeau nuit, rouge en [error]. Réutilise le toast
/// de l'accueil (26 px de marge, 92 px du bas).
void showPlancheToast(
  BuildContext context,
  String message, {
  bool error = false,
}) => showHomeToast(context, message, warning: error);

/// Feuille détachée de la maquette (`.sheet`) : 10 px de marge sur les côtés,
/// 18 px sous la feuille, rayon 22, poignée de 36×5, voile bleu nuit.
Future<T?> showPlancheSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxHeightFactor = .9,
  bool pinnedHeader = false,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: PlancheColors.scrim,
  elevation: 0,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
  ),
  builder: (sheetContext) =>
      _DetachedSheet(pinnedHeader: pinnedHeader, child: builder(sheetContext)),
);

class const _DetachedSheet({
  required final Widget child,
  required final bool pinnedHeader,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        PlancheLayout.sheetInset,
        0,
        PlancheLayout.sheetInset,
        PlancheLayout.sheetBottom + media.viewInsets.bottom,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: PlancheColors.card,
          borderRadius: BorderRadius.circular(PlancheLayout.sheetRadius),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(PlancheLayout.sheetRadius),
          child: Material(
            color: Colors.transparent,
            child: Stack(
              children: [
                if (pinnedHeader)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 18, 0, 12),
                    child: child,
                  )
                else
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(0, 18, 0, 28),
                    child: child,
                  ),
                Positioned(
                  top: 7,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: SizedBox(
                      width: 36,
                      height: 5,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: PlancheColors.switchOff,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(3),
                          ),
                        ),
                      ),
                    ),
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

/// Titre de feuille (`.sh`) : 17/24 gras.
class const PlancheSheetTitle(final String title, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: TextStyle(
          fontSize: 17,
          height: 24 / 17,
          fontWeight: FontWeight.w600,
          color: PlancheColors.text,
        ),
      ),
    ),
  );
}

/// Option de feuille (`.so`) : icône de 20 px, libellé, sous-titre facultatif
/// et coche quand l'option est choisie.
class const PlancheSheetOption({
  super.key,
  required final String label,
  required final VoidCallback? onTap,
  final IconData? icon,
  final Color? iconColor,
  final String? sub,
  final bool selected = false,
  final bool showCheck = false,
  final bool danger = false,
  final bool muted = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = danger
        ? PlancheColors.error
        : muted
        ? PlancheColors.text2
        : PlancheColors.text;
    return Semantics(
      button: true,
      selected: selected,
      label: sub == null ? label : '$label, $sub',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          color: selected ? const Color(0x141A6F84) : null,
          child: Row(
            spacing: 12,
            children: [
              if (icon != null)
                Icon(
                  icon,
                  size: 20,
                  color:
                      iconColor ??
                      (danger ? PlancheColors.error : PlancheColors.muted),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        height: 20 / 15,
                        color: color,
                      ),
                    ),
                    if (sub != null) Text(sub!, style: PlancheText.t2),
                  ],
                ),
              ),
              if (selected || showCheck)
                Opacity(
                  opacity: selected ? 1 : 0,
                  child: Icon(
                    PlancheIcons.check,
                    size: 20,
                    color: PlancheColors.accentDark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Corps d'une feuille de saisie (`.sp`) : 10 px de marge, 12 px entre blocs.
class const PlancheSheetBody({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: children,
    ),
  );
}

/// Boîte de confirmation (`.dlg`) : titre à icône, message, puis deux boutons
/// ou deux actions texte alignées à droite ([textActions], variante `.dlgb`).
class const PlancheDialog({
  super.key,
  required final String title,
  final String? message,
  final IconData? icon,
  final PlancheTone tone = PlancheTone.neutral,
  final Widget? content,
  final List<Widget> actions = const [],
  final bool textActions = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final titleColor = tone == PlancheTone.neutral
        ? PlancheColors.text
        : tone.foreground;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 24, 10, 16),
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
                  if (icon != null) Icon(icon, size: 23, color: titleColor),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          height: 24 / 18,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (message != null)
                Text(
                  message!,
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    color: PlancheColors.text2,
                  ),
                ),
              ?content,
              if (actions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: textActions
                      ? Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 4,
                          children: actions,
                        )
                      : Row(
                          spacing: 8,
                          children: [
                            for (final action in actions)
                              Expanded(child: action),
                          ],
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showPlancheDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showDialog<T>(
  context: context,
  useRootNavigator: true,
  barrierColor: PlancheColors.scrim,
  builder: builder,
);

/// Confirmation à deux issues : vrai si l'utilisateur confirme. [destructive]
/// peint le titre et le bouton en rouge ; [textActions] choisit la variante
/// à deux actions texte alignées à droite.
Future<bool> confirmPlancheDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Annuler',
  bool destructive = false,
  bool textActions = false,
  IconData? icon,
}) async {
  final tone = destructive ? PlancheTone.danger : PlancheTone.neutral;
  final confirmed = await showPlancheDialog<bool>(
    context,
    builder: (dialogContext) => PlancheDialog(
      title: title,
      message: message,
      icon: icon ?? (destructive ? PlancheIcons.warning : null),
      tone: tone,
      textActions: textActions,
      actions: textActions
          ? [
              PlancheTextButton(
                label: cancelLabel,
                neutral: true,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              PlancheTextButton(
                label: confirmLabel,
                danger: destructive,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ]
          : [
              PlancheTextButton(
                label: cancelLabel,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              PlancheButton(
                label: confirmLabel,
                color: destructive ? PlancheColors.error : PlancheColors.accent,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ],
    ),
  );
  return confirmed ?? false;
}
