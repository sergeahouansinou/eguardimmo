import 'package:flutter/material.dart';

import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';

/// Racine d'un écran financier : [SpaceRoot] et, à gauche de la cloche, un
/// bouton d'action d'en-tête (le kit n'offre pas d'emplacement pour lui).
class const FinanceRoot({
  super.key,
  required final String subtitle,
  required final String title,
  required final Widget body,
  required final IconData actionIcon,
  required final String actionLabel,
  required final VoidCallback? onAction,
  final Widget? titleAction,
}) extends StatelessWidget {
  static const _bellWidth = 44.0;
  static const _bellGutter = 16.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SpaceRoot(
          subtitle: subtitle,
          title: title,
          titleAction: titleAction,
          body: body,
        ),
        Positioned(
          top: 2,
          right: _bellGutter + _bellWidth,
          child: SpIconButton(
            icon: actionIcon,
            label: actionLabel,
            onPressed: onAction,
          ),
        ),
      ],
    );
  }
}

/// Carte blanche à filet de 1 px et coins de 14, sans filets intérieurs.
class const FinanceCard({
  super.key,
  required final Widget child,
  final EdgeInsetsGeometry padding = EdgeInsets.zero,
  final VoidCallback? onTap,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HomeColors.control),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: onTap == null
            ? content
            : Semantics(
                button: true,
                label: semanticLabel,
                child: InkWell(onTap: onTap, child: content),
              ),
      ),
    );
  }
}

/// Filet horizontal entre deux blocs d'une carte.
class const FinanceRule({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 1, child: ColoredBox(color: SpColors.line));
}

/// Titre de section de la fiche : 13/18 gras, 18 px au-dessus, 2 px dessous.
class const FinanceHead({super.key, required final String title})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 2),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          height: 18 / 13,
          fontWeight: FontWeight.w600,
          color: HomeColors.text,
        ),
      ),
    ),
  );
}

/// Ligne libellé / valeur de 40 px d'une carte de synthèse.
class const FinanceKv({
  super.key,
  required final String label,
  required final String value,
  final Color? valueColor,
  final EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 10,
  ),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      spacing: 8,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              height: 20 / 13,
              color: HomeColors.muted,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              height: 20 / 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? HomeColors.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Pastille de statut : texte coloré 12/16 gras.
class const FinanceTag({
  super.key,
  required final String label,
  required final Color color,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 5,
    children: [
      if (icon != null)
        ExcludeSemantics(child: Icon(icon, size: 11, color: color)),
      Text(
        label,
        style: TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    ],
  );
}

abstract final class FinanceColors() {
  static const credit = SpColors.okDark;
  static const debit = HomeColors.error;
}

abstract final class FinanceIcons() {
  static const emptyReports = IconData(0xf8d0, fontFamily: 'AuthIcons');
  static const transfer = IconData(0xf516, fontFamily: 'AuthIcons');
  static const returned = IconData(0xf403, fontFamily: 'AuthIcons');
  static const published = IconData(0xf3ff, fontFamily: 'AuthIcons');
}

Rect? originOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Ligne libellé / valeur à filet inférieur d'une liste sans carte.
class const FinanceRuledKv({
  super.key,
  required final String label,
  required final String value,
  final Color? valueColor,
  final bool last = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: SpColors.line)),
    ),
    child: FinanceKv(
      label: label,
      value: value,
      valueColor: valueColor,
      padding: const EdgeInsets.symmetric(vertical: 9),
    ),
  );
}
