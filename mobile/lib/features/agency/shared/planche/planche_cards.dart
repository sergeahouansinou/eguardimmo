import 'package:flutter/material.dart';

import 'planche_icons.dart';
import 'planche_rows.dart';
import 'planche_style.dart';
import 'planche_thumb.dart';

/// Carte de registre (`.cd`) : corps libre à gauche, chevron de 34 px à droite.
/// Posée dans un [PlancheRegister], elle perd son propre cadre.
class const PlancheRegisterCard({
  super.key,
  required final List<Widget> children,
  final VoidCallback? onTap,
  final String? semanticLabel,
  final bool chevron = true,
  final double gap = 6,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final body = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: gap,
                children: children,
              ),
            ),
          ),
          if (chevron)
            const SizedBox(
              width: 34,
              child: ExcludeSemantics(
                child: Center(
                  child: Icon(
                    PlancheIcons.chevron,
                    size: 15,
                    color: PlancheColors.chevron,
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 14),
        ],
      ),
    );
    if (onTap == null) return body;
    return Semantics(
      button: true,
      label: semanticLabel,
      container: true,
      child: InkWell(onTap: onTap, child: body),
    );
  }
}

/// Carte d'élément de liste (`.ec`) : statuts et note en tête, vignette et
/// titre, puis pied à deux mentions (qui à gauche, date à droite).
class const PlancheEntityCard({
  super.key,
  required final Widget badges,
  required final String title,
  final String? note,
  final String? subtitle,
  final IconData subtitleIcon = PlancheIcons.pin,
  final Widget? thumb,
  final bool showThumb = true,
  final String? footLeft,
  final IconData footLeftIcon = PlancheIcons.person,
  final String? footRight,
  final IconData footRightIcon = PlancheIcons.calendar,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheRegisterCard(
      onTap: onTap,
      gap: 7,
      children: [
        Row(
          spacing: 6,
          children: [
            Expanded(child: badges),
            if (note != null)
              Flexible(
                child: Text(
                  note!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: PlancheText.t3,
                ),
              ),
          ],
        ),
        Row(
          spacing: 10,
          children: [
            if (showThumb) thumb ?? const PlancheThumb(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t1,
                  ),
                  if (subtitle != null)
                    Row(
                      spacing: 4,
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            subtitleIcon,
                            size: 13,
                            color: PlancheColors.muted,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PlancheText.t2,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
        if (footLeft != null || footRight != null)
          Row(
            spacing: 12,
            children: [
              if (footLeft != null)
                Flexible(
                  child: PlancheMeta(text: footLeft!, icon: footLeftIcon),
                ),
              const Spacer(),
              if (footRight != null)
                Flexible(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: PlancheMeta(text: footRight!, icon: footRightIcon),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
