import 'package:flutter/material.dart';

import '../../../features/sebook/widgets/home/home_sheet.dart';
import 'planche_icons.dart';
import 'planche_style.dart';
import 'planche_tappable.dart';

/// Feuille basse `.sheet` (réutilise [showHomeSheet] : fond blanc, coins
/// hauts à 16, poignée 36×5, voile à 40 %). `title` pose le `.sh` de 17/24 ;
/// `subtitle` la ligne discrète dessous. Le contenu défile si besoin.
Future<T?> showPlancheSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
  String? subtitle,
  double maxHeightFactor = .92,
}) => showHomeSheet<T>(
  context,
  maxHeightFactor: maxHeightFactor,
  builder: (context) =>
      _SheetBody(title: title, subtitle: subtitle, child: builder(context)),
);

class const _SheetBody({
  required final String? title,
  required final String? subtitle,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final heading = title;
    final detail = subtitle;
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (heading != null)
            Semantics(
              header: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(heading, style: PlancheText.sheetTitle),
                    if (detail != null) Text(detail, style: PlancheText.t2),
                  ],
                ),
              ),
            ),
          Flexible(child: SingleChildScrollView(child: child)),
        ],
      ),
    );
  }
}

/// Option de feuille `.so` : 52 px, icône de 20 px discrète, libellé de 15 px,
/// coche teal quand `selected`. `tone` : `neutral` pour « Fermer » (texte
/// secondaire), `danger` pour une action destructive.
class const PlancheSheetOption({
  super.key,
  required final String label,
  required final VoidCallback? onTap,
  final IconData? icon,
  final bool selected = false,
  final PlancheTone? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final glyph = icon;
    final color = switch (tone) {
      PlancheTone.danger => PlancheColors.error,
      PlancheTone.neutral => PlancheColors.text2,
      _ => PlancheColors.text,
    };
    return PlancheTappable(
      onTap: onTap,
      selected: selected,
      minWidth: 0,
      minHeight: PlancheLayout.rowMinHeight,
      fill: true,
      focusRadius: 0,
      builder: (context, pressed) => ColoredBox(
        color: pressed ? PlancheColors.pressed : Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlancheLayout.rowMinHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              spacing: 12,
              children: [
                if (glyph != null)
                  ExcludeSemantics(
                    child: Icon(
                      glyph,
                      size: 20,
                      color: tone == PlancheTone.danger
                          ? PlancheColors.error
                          : PlancheColors.muted,
                    ),
                  ),
                Expanded(
                  child: Text(
                    label,
                    style: PlancheText.option.copyWith(color: color),
                  ),
                ),
                if (selected)
                  const ExcludeSemantics(
                    child: Icon(
                      PlancheIcons.checkmark,
                      size: 20,
                      color: PlancheColors.accent,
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

/// Corps de feuille `.sp` : marges 4/16/8, éléments espacés de 12 px.
class const PlancheSheetPanel({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: children,
      ),
    );
  }
}
