import 'package:flutter/material.dart';

import 'planche_badge.dart';
import 'planche_icon_tile.dart';
import 'planche_icons.dart';
import 'planche_style.dart';
import 'planche_switch.dart';
import 'planche_tappable.dart';

/// Ligne `.li` d'une [PlancheList] : 52 px minimum, icône nue, titre w500 et
/// sous-titre, puis statut, widget libre, interrupteur ou chevron.
///
/// - `overline` : petit libellé `.t3` au-dessus du titre (fiches d'informations).
/// - `danger` : variante `.dgr` (titre et icône rouges, chevron pâle).
/// - `switchValue` + `onSwitchChanged` : la ligne entière bascule le réglage.
/// - `showChevron` : par défaut, chevron seulement si la ligne est tactile et
///   sans autre élément à droite.
/// - `ellipsize` : une seule ligne coupée par « … » comme `.ell` ; sinon le
///   texte passe à la ligne (texte agrandi sans débordement).
class const PlancheRow({
  super.key,
  required final String title,
  final String? subtitle,
  final String? overline,
  final IconData? icon,
  final PlancheTone iconTone = PlancheTone.info,
  final Widget? leading,
  final PlancheBadge? badge,
  final Widget? trailing,
  final VoidCallback? onTap,
  final bool? showChevron,
  final bool danger = false,
  final bool? switchValue,
  final ValueChanged<bool>? onSwitchChanged,
  final bool ellipsize = false,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final glyph = icon;
    final lead = leading;
    final sub = subtitle;
    final over = overline;
    final badgeWidget = badge;
    final extra = trailing;
    final toggle = switchValue;
    final toggleChanged = onSwitchChanged;
    final hasSwitch = toggle != null;
    final tap = hasSwitch && toggleChanged != null
        ? () => toggleChanged(!toggle)
        : onTap;
    final chevron = showChevron ?? (tap != null && extra == null && !hasSwitch);
    final tone = danger ? PlancheTone.danger : iconTone;
    final titleColor = danger ? PlancheColors.error : PlancheColors.text;
    final lines = ellipsize ? 1 : null;
    final overflow = ellipsize ? TextOverflow.ellipsis : TextOverflow.clip;
    final interactiveTrailing = extra != null || hasSwitch;

    Widget content(bool pressed) => ColoredBox(
      color: pressed ? PlancheColors.pressed : Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: PlancheLayout.rowMinHeight,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: interactiveTrailing ? 4 : 10,
          ),
          child: Row(
            spacing: 12,
            children: [
              ?lead,
              if (lead == null && glyph != null)
                PlancheIconTile(icon: glyph, tone: tone),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: interactiveTrailing ? 6 : 0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (over != null)
                        Text(
                          over,
                          maxLines: lines,
                          overflow: overflow,
                          style: PlancheText.t3,
                        ),
                      Text(
                        title,
                        maxLines: lines,
                        overflow: overflow,
                        style: PlancheText.rowTitle.copyWith(color: titleColor),
                      ),
                      if (sub != null)
                        Text(
                          sub,
                          maxLines: lines,
                          overflow: overflow,
                          style: PlancheText.t2,
                        ),
                    ],
                  ),
                ),
              ),
              if (badgeWidget != null)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .34,
                  ),
                  child: badgeWidget,
                ),
              ?extra,
              if (hasSwitch) PlancheSwitchTrack(value: toggle),
              if (chevron)
                ExcludeSemantics(
                  child: Icon(
                    PlancheIcons.chevronRight,
                    size: 16,
                    color: danger
                        ? PlancheColors.errorBorder
                        : PlancheColors.muted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (tap == null) {
      return Semantics(
        container: true,
        label: semanticLabel,
        excludeSemantics: semanticLabel != null,
        child: content(false),
      );
    }
    return Semantics(
      toggled: hasSwitch ? toggle : null,
      child: PlancheTappable(
        onTap: tap,
        minWidth: 0,
        minHeight: 0,
        fill: true,
        semanticLabel: semanticLabel,
        focusRadius: 0,
        builder: (context, pressed) => content(pressed),
      ),
    );
  }
}
