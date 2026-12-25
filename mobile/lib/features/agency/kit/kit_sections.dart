import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'kit_style.dart';

/// Titre de section (.sech) : libellé de 13 px suivi d'un filet, action facultative.
class const KitSection({
  super.key,
  required final String title,
  final Widget? trailing,
  final bool rule = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SizedBox(
        height: 26,
        child: LayoutBuilder(
          builder: (context, box) => Row(
            spacing: 12,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: box.maxWidth * (trailing == null ? .6 : .55),
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KitText.section,
                  ),
                ),
              ),
              Expanded(child: rule ? const _Rule() : const SizedBox.shrink()),
              if (trailing case final action?)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .35),
                  child: action,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Rule() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 1, child: ColoredBox(color: KitColors.line));
}

/// Registre (.reg, .lst) : un seul cadre blanc, un filet entre deux lignes.
class const KitRegister({
  super.key,
  required final List<Widget> children,
  final EdgeInsetsGeometry padding = EdgeInsets.zero,
  final double radius = 14,
  Color? borderColor,
}) extends StatelessWidget {
  final Color? _borderColor = borderColor;
  Color get borderColor => _borderColor ?? KitColors.border;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KitColors.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: KitColors.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Bloc à plat de la maquette (.card) : sans fond ni cadre.
class const KitCard({
  super.key,
  required final List<Widget> children,
  final double gap = 8,
  final bool framed = false,
  final EdgeInsetsGeometry padding = const EdgeInsets.symmetric(vertical: 2),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: children,
    );
    if (!framed) return Padding(padding: padding, child: column);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: KitColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KitColors.border),
      ),
      child: column,
    );
  }
}

/// Ligne clé-valeur (.kvr) : libellé discret à gauche, valeur en gras à droite.
class const KitKeyValue({
  super.key,
  required final String label,
  required final String value,
  final Color? valueColor,
  final bool last = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label : $value',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: KitColors.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: LayoutBuilder(
            builder: (context, box) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 8,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .55),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      color: KitColors.muted,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      fontWeight: FontWeight.w600,
                      color: valueColor ?? KitColors.text,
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

/// Liste de clés-valeurs sans cadre, avec filet entre les lignes.
class const KitFacts({super.key, required final List<(String, String)> rows})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < rows.length; i++)
        KitKeyValue(
          label: rows[i].$1,
          value: rows[i].$2,
          last: i == rows.length - 1,
        ),
    ],
  );
}

/// Phrase d'en-tête (.say) : les nombres sont surlignés.
class const KitHeadline({
  super.key,
  required final List<KitHeadlineSpan> spans,
  final double size = 26,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: size,
      height: (size + 8) / size,
      fontWeight: FontWeight.w600,
      letterSpacing: -.02 * size,
      color: KitColors.text,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            for (final span in spans)
              if (span.tone == null)
                TextSpan(text: span.text)
              else
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          span.tone!.withValues(alpha: .3),
                          span.tone!.withValues(alpha: .3),
                        ],
                        stops: const [0, .68, .68, 1],
                      ),
                    ),
                    child: Text(
                      span.text,
                      style: style.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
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

class const KitHeadlineSpan(final String text, {final Color? tone}) {
  static Color get accent =>
      EgBrightness.pick(const Color(0xFF1A6F84), EgTokens.darkActionOnSubtle);
  static Color get danger => KitColors.error;
}

/// État vide centré, sans cadre (.emp) : pastille d'icône, titre, message.
class const KitEmpty({
  super.key,
  required final String title,
  final String? message,
  final IconData icon = KitIcons.people,
  final Widget? action,
  final double verticalPadding = 40,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32, vertical: verticalPadding),
      child: Semantics(
        container: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: KitColors.accentPale,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: KitColors.accent),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 20 / 15,
                fontWeight: FontWeight.w600,
                color: KitColors.text,
              ),
            ),
            if (message != null)
              Text(message!, textAlign: TextAlign.center, style: KitText.sub),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Note discrète précédée d'une icône (.note).
class const KitNote({
  super.key,
  required final String text,
  final IconData icon = KitIcons.warning,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Icon(icon, size: 14, color: color),
        Expanded(
          child: Text(text, style: KitText.sub.copyWith(color: color)),
        ),
      ],
    );
  }
}
