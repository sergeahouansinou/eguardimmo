import 'package:flutter/material.dart';

import 'space_style.dart';

/// Bloc blanc à filet de 1 px, coins de 14, lignes séparées par un filet.
class const RegGroup({
  super.key,
  required final List<Widget> children,
  final EdgeInsetsGeometry margin = EdgeInsets.zero,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomeColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: HomeColors.control),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const _Rule(),
                children[i],
              ],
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
      const SizedBox(height: 1, child: ColoredBox(color: SpColors.line));
}

/// Ligne tactile d'un [RegGroup] : marges 12/14.
class const RegRow({
  super.key,
  required final Widget child,
  final VoidCallback? onTap,
  final String? semanticLabel,
  final EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  ),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    if (onTap == null) return content;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

/// Titre de section : 13/18 gras, 14 px au-dessus.
class const SectionHead({
  super.key,
  required final String title,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 2),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Expanded(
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
            if (trailing != null) Flexible(child: trailing!),
          ],
        ),
      ),
    );
  }
}

/// Libellé à gauche, valeur à droite (13/18).
class const KvLine({
  super.key,
  required final String label,
  required final String value,
  final Color? valueColor,
  final bool strong = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 12,
      children: [
        Flexible(
          child: Text(
            label,
            style: SpText.row.copyWith(color: HomeColors.muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: SpText.row.copyWith(
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
              color: valueColor ?? HomeColors.text,
            ),
          ),
        ),
      ],
    );
  }
}

class const KpiItem({
  required final String label,
  required final String value,
  final Color? color,
}) {}

/// Grille de chiffres sur deux colonnes à filets de 1 px.
class const KpiGrid({
  super.key,
  required final List<KpiItem> items,
  final bool big = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final pair = items.skip(i).take(2).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Kpi(item: pair[0], big: big),
              ),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: SpColors.line,
              ),
              Expanded(
                child: pair.length > 1
                    ? _Kpi(item: pair[1], big: big)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return RegGroup(children: rows);
  }
}

class const _Kpi({required final KpiItem item, required final bool big})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            item.label,
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w500,
              color: HomeColors.muted,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              item.value,
              maxLines: 1,
              style: TextStyle(
                fontSize: big ? 24 : 20,
                height: big ? 32 / 24 : 28 / 20,
                fontWeight: FontWeight.w600,
                color: item.color ?? HomeColors.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum StatusTone(final Color color) {
  ok(SpColors.okDark),
  warn(SpColors.warnDark),
  info(HomeColors.accentDark),
  error(HomeColors.error),
  neutral(HomeColors.text2),
}

class const StatusPart(final String label, final StatusTone tone) {}

/// Statuts en texte coloré 12/16 gras, séparés par un point médian.
class const StatusLine({super.key, required final List<StatusPart> parts})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) {
        spans.add(
          const TextSpan(
            text: ' · ',
            style: TextStyle(color: SpColors.dot, fontWeight: FontWeight.w400),
          ),
        );
      }
      spans.add(
        TextSpan(
          text: parts[i].label,
          style: TextStyle(color: parts[i].tone.color),
        ),
      );
    }
    return Text.rich(
      TextSpan(children: spans),
      style: const TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Note discrète : icône de 14 px et texte 12/16.
class const NoteLine({
  super.key,
  required final String text,
  final IconData icon = SpIcons.lock,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: ExcludeSemantics(
            child: Icon(icon, size: 14, color: HomeColors.muted),
          ),
        ),
        Expanded(child: Text(text, style: SpText.support)),
      ],
    );
  }
}

/// Liste vide : pastille de 72 px, titre, phrase et action facultative.
class const SpEmpty({
  super.key,
  required final IconData icon,
  required final String title,
  required final String message,
  final List<Widget> actions = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: HomeColors.accentTint,
              ),
              child: Icon(icon, size: 30, color: HomeColors.accentDark),
            ),
          ),
          Text(title, textAlign: TextAlign.center, style: SpText.heading),
          Text(message, textAlign: TextAlign.center, style: SpText.support),
          if (actions.isNotEmpty) const SizedBox(height: 4),
          ...actions,
        ],
      ),
    );
  }
}

/// Titre de bloc à plat : 13/18 gras.
class const SpCap({super.key, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          height: 18 / 13,
          fontWeight: FontWeight.w600,
          color: HomeColors.text,
        ),
      ),
    );
  }
}

class const KvEntry(
  final String label,
  final String value, {
  final Color? color,
  final bool big = false,
}) {}

/// Table libellé / valeur : lignes de 13/20 à filet, valeur grasse à droite.
class const KvTable({super.key, required final List<KvEntry> rows})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          DecoratedBox(
            decoration: BoxDecoration(
              border: i == rows.length - 1
                  ? null
                  : const Border(bottom: BorderSide(color: SpColors.line)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 8,
                children: [
                  Flexible(
                    child: Text(
                      rows[i].label,
                      style: SpText.row.copyWith(
                        height: 20 / 13,
                        color: HomeColors.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].value,
                      textAlign: TextAlign.right,
                      style: SpText.row.copyWith(
                        height: 20 / 13,
                        fontSize: rows[i].big ? 16 : 13,
                        fontWeight: FontWeight.w600,
                        color: rows[i].color ?? HomeColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Pastille d'étiquette (caractéristique, équipement).
class const SpTag({
  super.key,
  required final String text,
  final bool tint = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint ? const Color(0x1A1A6F84) : const Color(0x0D14202A),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          height: 20 / 11,
          color: tint ? HomeColors.accentDark : HomeColors.text2,
        ),
      ),
    );
  }
}

/// Pastille ronde ou arrondie à pictogramme (28 px par défaut).
class const SpIco({
  super.key,
  required final IconData icon,
  final StatusTone tone = StatusTone.info,
  final double size = 28,
  final double radius = 9,
  final double glyph = 16,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (tone) {
      StatusTone.error => (SpColors.errorTint, HomeColors.error),
      StatusTone.warn => (SpColors.warnTint, SpColors.warnDark),
      StatusTone.ok => (SpColors.okTint, SpColors.okDark),
      StatusTone.neutral => (HomeColors.surface, HomeColors.text2),
      StatusTone.info => (HomeColors.accentTint, HomeColors.accentDark),
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Icon(icon, size: glyph, color: fg),
      ),
    );
  }
}
