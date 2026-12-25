import 'package:flutter/material.dart';

import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_icon_tile.dart';
import '../../org_ui/ag_style.dart';

/// Ligne de chiffre du hub (`.tc`) : icône, trois lignes de texte, chiffre à
/// droite. Pendant la lecture le chiffre est un gabarit ; en cas d'échec la
/// ligne annonce l'erreur et un appui relance la lecture.
class const HubFigureRow({
  super.key,
  required final IconData icon,
  required final String title,
  required final String subtitle,
  required final String hint,
  required final VoidCallback onTap,
  final AgTone tone = AgTone.info,
  final String? figure,
  Color? figureColor,
  final bool loading = false,
  final String? failure,
}) extends StatelessWidget {
  final Color? _figureColor = figureColor;
  Color get figureColor => _figureColor ?? AgC.text;

  @override
  Widget build(BuildContext context) {
    final failed = failure != null;
    final Widget trailing;
    if (failed) {
      trailing = Text(
        'Réessayer',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AgC.error,
        ),
      );
    } else if (loading || figure == null) {
      trailing = SizedBox(
        width: 64,
        height: 14,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AgC.surface,
            borderRadius: const BorderRadius.all(Radius.circular(4)),
          ),
        ),
      );
    } else {
      trailing = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          figure!,
          maxLines: 1,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontSize: 15,
            height: 20 / 15,
            fontWeight: FontWeight.w800,
            color: figureColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      label: failed
          ? 'Réessayer : $title'
          : [title, subtitle, hint, ?figure].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AgLayout.rowPadding,
          child: Row(
            spacing: 12,
            children: [
              AgIconTile(icon: icon, tone: failed ? AgTone.error : tone),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.title,
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.caption,
                    ),
                    Text(
                      failure ?? hint,
                      maxLines: failed ? 3 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: failed ? AgText.error : AgText.tiny,
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 132),
                child: trailing,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
