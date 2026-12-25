import 'package:flutter/material.dart';

import 'planche_badge.dart';
import 'planche_icons.dart';
import 'planche_style.dart';

/// Ligne clé-valeur (`.kvr`) : libellé discret à gauche, valeur grasse à
/// droite, filet dessous sauf pour la dernière ligne ([divider] faux).
class const PlancheKvr({
  super.key,
  required final String label,
  final String? value,
  final Widget? valueWidget,
  final Color? valueColor,
  final bool divider = true,
  final bool compact = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shown =
        valueWidget ??
        Text(
          value ?? '',
          textAlign: TextAlign.end,
          style: PlancheText.kvrValue.copyWith(color: valueColor),
        );
    return Semantics(
      container: true,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: compact ? 3 : 9),
        decoration: BoxDecoration(
          border: divider && !compact
              ? Border(bottom: BorderSide(color: PlancheColors.line))
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 8,
          children: [
            Flexible(flex: 2, child: Text(label, style: PlancheText.kvr)),
            Flexible(
              flex: 3,
              child: Align(alignment: Alignment.centerRight, child: shown),
            ),
          ],
        ),
      ),
    );
  }
}

/// Suite de lignes clé-valeur : le filet disparaît sous la dernière.
class const PlancheKvrList({
  super.key,
  required final List<(String, String)> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < rows.length; i++)
        PlancheKvr(
          label: rows[i].$1,
          value: rows[i].$2,
          divider: i < rows.length - 1,
        ),
    ],
  );
}

/// Titre de section (`.sech`) : intitulé gras puis filet fin ; [rule] faux
/// quand un cadre blanc suit, [trailing] pour un compte ou une action.
class const PlancheSectionHeader({
  super.key,
  required final String title,
  final Widget? trailing,
  final bool rule = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 26),
        child: LayoutBuilder(
          builder: (context, box) => Row(
            spacing: 12,
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.section,
                  ),
                ),
              ),
              Expanded(
                child: rule
                    ? ColoredBox(
                        color: PlancheColors.line,
                        child: const SizedBox(height: 1),
                      )
                    : const SizedBox.shrink(),
              ),
              if (trailing != null)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .6),
                  child: trailing,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Carte à plat (`.card`) : sans cadre par défaut, [boxed] pour le cadre blanc
/// de rayon 14 (`.card.flat`, `.card.bar`).
class const PlancheCard({
  super.key,
  required final Widget child,
  final bool boxed = false,
  final EdgeInsetsGeometry? padding,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inner = Padding(
      padding:
          padding ??
          (boxed
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
              : const EdgeInsets.symmetric(vertical: 2)),
      child: child,
    );
    final body = boxed
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: PlancheColors.card,
              borderRadius: BorderRadius.circular(PlancheLayout.radius),
              border: Border.all(color: PlancheColors.border),
            ),
            child: inner,
          )
        : inner;
    if (onTap == null) return body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: body,
    );
  }
}

/// Registre (`.reg`, `.lst`) : un cadre blanc de rayon 14, un filet entre
/// chaque ligne.
class const PlancheRegister({
  super.key,
  required final List<Widget> children,
  final EdgeInsetsGeometry padding = EdgeInsets.zero,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlancheColors.card,
        borderRadius: BorderRadius.circular(PlancheLayout.radius),
        border: Border.all(color: PlancheColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PlancheLayout.radius - 1),
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  ColoredBox(
                    color: PlancheColors.line,
                    child: const SizedBox(height: 1),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne de liste (`.li`) : icône nue de 20 px, titre et sous-titre, fin de
/// ligne libre ou chevron.
class const PlancheListItem({
  super.key,
  required final String title,
  final String? subtitle,
  final IconData? icon,
  final PlancheTone tone = PlancheTone.info,
  final Widget? trailing,
  final bool chevron = false,
  final VoidCallback? onTap,
  final EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 10,
  ),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: padding,
        child: Row(
          spacing: 12,
          children: [
            if (icon != null) PlancheIco(icon: icon!, tone: tone),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t1,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t2,
                    ),
                ],
              ),
            ),
            ?trailing,
            if (chevron)
              ExcludeSemantics(
                child: Icon(
                  PlancheIcons.chevron,
                  size: 15,
                  color: PlancheColors.chevron,
                ),
              ),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/// Icône nue de 24 px (`.ico`) ; teinte selon le ton.
class const PlancheIco({
  super.key,
  required final IconData icon,
  final PlancheTone tone = PlancheTone.info,
  final double size = 20,
  final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 24,
      child: Icon(icon, size: size, color: color ?? tone.iconColor),
    ),
  );
}

/// Indication discrète (`.note`) : petite icône et texte de 12 px.
class const PlancheNote({
  super.key,
  required final String text,
  final IconData icon = PlancheIcons.info,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? PlancheColors.muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: ExcludeSemantics(child: Icon(icon, size: 14, color: color)),
        ),
        Expanded(
          child: Text(text, style: PlancheText.t2.copyWith(color: color)),
        ),
      ],
    );
  }
}

/// Mention d'une carte (`.mt`) : icône de 13 px et texte de 12 px.
class const PlancheMeta({
  super.key,
  required final String text,
  final IconData? icon,
  Color? color,
  final FontWeight? weight,
  final int maxLines = 1,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? PlancheColors.muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (icon != null)
          ExcludeSemantics(child: Icon(icon, size: 13, color: color)),
        Flexible(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: weight,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Cercle d'illustration (`.circ`, 72 px) des états vides et des succès.
class const PlancheCircle({
  super.key,
  required final IconData icon,
  final PlancheTone tone = PlancheTone.info,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      PlancheTone.warning => (PlancheColors.warnTint, PlancheColors.warnDark),
      PlancheTone.danger => (PlancheColors.errorTint, PlancheColors.error),
      _ => (PlancheColors.infoTint, PlancheColors.accent),
    };
    return ExcludeSemantics(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, size: 32, color: foreground),
      ),
    );
  }
}

/// État vide (`.emp`) : cercle, titre, phrase et action facultative.
class const PlancheEmpty({
  super.key,
  required final String title,
  required final String message,
  final IconData icon = PlancheIcons.home,
  final PlancheTone tone = PlancheTone.info,
  final Widget? action,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Semantics(
        container: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            PlancheCircle(icon: icon, tone: tone),
            const SizedBox(height: 2),
            Text(
              title,
              textAlign: TextAlign.center,
              style: PlancheText.heading.copyWith(fontSize: 15),
            ),
            Text(message, textAlign: TextAlign.center, style: PlancheText.t2),
            if (action != null) ...[const SizedBox(height: 2), action!],
          ],
        ),
      ),
    );
  }
}
