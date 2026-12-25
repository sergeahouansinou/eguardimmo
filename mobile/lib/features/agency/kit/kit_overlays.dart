import 'package:flutter/material.dart';

import '../../sebook/widgets/home/home_toast.dart';
import 'kit_buttons.dart';
import 'kit_style.dart';

/// Feuille modale détachée de la maquette : 10 px sur les côtés, 18 px en bas,
/// rayon de 22, poignée de 36×5, voile bleu nuit à 40 %.
Future<T?> showKitSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxHeightFactor = .9,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x6614202A),
  elevation: 0,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
  ),
  builder: (context) => _SheetFrame(child: builder(context)),
);

class const _SheetFrame({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        KitLayout.sheetSide,
        0,
        KitLayout.sheetSide,
        KitLayout.sheetBottom + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: KitColors.card,
          borderRadius: BorderRadius.circular(KitLayout.sheetRadius),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 12),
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
                      color: KitColors.toggleOff,
                      borderRadius: const BorderRadius.all(Radius.circular(3)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Titre de feuille (.sh) : 17 px, gras.
class const KitSheetTitle(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 17,
          height: 24 / 17,
          fontWeight: FontWeight.w600,
          color: KitColors.text,
        ),
      ),
    ),
  );
}

/// Option de feuille (.so) : icône grise de 20 px et libellé de 15 px, 52 px de haut.
class const KitSheetOption({
  super.key,
  required final String label,
  required final VoidCallback? onTap,
  final IconData? icon,
  Color? color,
  final bool selected = false,
  final String? detail,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 12,
              children: [
                if (icon != null) Icon(icon, size: 20, color: KitColors.muted),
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
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: selected ? KitColors.accentDark : color,
                        ),
                      ),
                      if (detail != null) Text(detail!, style: KitText.sub),
                    ],
                  ),
                ),
                if (selected)
                  Icon(KitIcons.check, size: 18, color: KitColors.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Corps de feuille à champs (.sp) : 16 px sur les côtés, 12 px entre blocs.
class const KitSheetBody({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: children,
    ),
  );
}

/// Feuille de choix à une seule sélection ; renvoie l'option touchée.
Future<T?> showKitChoice<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  T? selected,
}) => showKitSheet<T>(
  context,
  builder: (sheetContext) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KitSheetTitle(title),
      Flexible(
        child: SingleChildScrollView(
          child: Column(
            children: [
              for (final (value, label) in options)
                KitSheetOption(
                  label: label,
                  selected: value == selected,
                  onTap: () => Navigator.of(sheetContext).pop(value),
                ),
            ],
          ),
        ),
      ),
    ],
  ),
);

/// Confirmation d'une action sensible : titre, explication, deux boutons.
Future<bool> showKitConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
  String cancelLabel = 'Annuler',
}) async {
  final answer = await showKitSheet<bool>(
    context,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSheetTitle(title),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            message,
            style: KitText.body.copyWith(color: KitColors.text2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              KitButton(
                label: confirmLabel,
                danger: danger,
                expanded: true,
                onPressed: () => Navigator.of(sheetContext).pop(true),
              ),
              Center(
                child: KitTextButton(
                  label: cancelLabel,
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return answer ?? false;
}

/// Message bref : bandeau nuit en bas d'écran, rouge pour un avertissement.
void showKitToast(
  BuildContext context,
  String message, {
  bool warning = false,
}) => showHomeToast(context, message, warning: warning);
