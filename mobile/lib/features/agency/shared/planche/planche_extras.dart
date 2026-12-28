import 'package:flutter/material.dart';

import '../../../../core/widgets/dashed_frame.dart';
import 'planche_badge.dart';
import 'planche_controls.dart';
import 'planche_icons.dart';
import 'planche_page.dart';
import 'planche_style.dart';

/// Zone de filtres fixe sous l'en-tête (`.fz`) : recherche et puces, 16 px de
/// marge, 8 px entre blocs.
class const PlancheFilterZone({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      PlanchePageScope.sideOf(context, 10),
      4,
      PlanchePageScope.sideOf(context, 10),
      0,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: children,
    ),
  );
}

/// Option exclusive d'une liste de choix (`.opt`, rôle radio) : pastille
/// ronde à gauche, titre et détail, fond bleu très pâle une fois choisie.
class const PlancheRadioRow({
  super.key,
  required final String title,
  required final bool selected,
  required final VoidCallback? onTap,
  final String? subtitle,
  final bool divider = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: subtitle == null ? title : '$title, $subtitle',
      child: InkWell(
        onTap: onTap,
        child: ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? const Color(0x121A6F84) : null,
              border: divider
                  ? Border(top: BorderSide(color: PlancheColors.line))
                  : null,
            ),
            child: Row(
              spacing: 10,
              children: [
                Icon(
                  selected ? PlancheIcons.checkCircleFill : PlancheIcons.circle,
                  size: 22,
                  color: selected
                      ? PlancheColors.accent
                      : PlancheColors.chevron,
                ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne à case à cocher (`.ck`) : case de 22 px et libellé, barré et grisé
/// une fois coché.
class const PlancheCheckRow({
  super.key,
  required final String label,
  required final bool checked,
  required final ValueChanged<bool>? onChanged,
  final bool divider = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!checked),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            border: divider
                ? Border(top: BorderSide(color: PlancheColors.line))
                : null,
          ),
          child: Row(
            spacing: 10,
            children: [
              PlancheCheck(value: checked),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    color: checked ? PlancheColors.muted : PlancheColors.text,
                    decoration: checked ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Zone de dépôt (`.drop`, `.idc`) : cadre pointillé bleu, icône et libellé.
class const PlancheDropZone({
  super.key,
  required final String label,
  required final VoidCallback? onTap,
  final IconData icon = PlancheIcons.paperclip,
  final double height = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: DashedFrame(
          color: PlancheColors.accent,
          fill: const Color(0x0D1A6F84),
          radius: 10,
          strokeWidth: 1.5,
          padding: const EdgeInsets.all(12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                Icon(icon, size: 22, color: PlancheColors.accentDark),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: PlancheColors.accentDark,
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

/// Lien « Ajouter des détails » des formulaires (`.xmore`).
class const PlancheMoreRow({
  super.key,
  required final String label,
  required final VoidCallback? onTap,
  final IconData icon = PlancheIcons.plusCircle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, size: 18, color: PlancheColors.accentDark),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w600,
                    color: PlancheColors.accentDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bandeau d'information (`.ban`, `.info`, `.alrt`, `.wn`) : cadre blanc de
/// rayon 12, icône teintée et texte.
class const PlancheBanner({
  super.key,
  required final String text,
  final IconData icon = PlancheIcons.info,
  final PlancheTone tone = PlancheTone.info,
  final Widget? action,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PlancheColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PlancheColors.border),
      ),
      child: Row(
        spacing: 10,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 20, color: tone.iconColor)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: PlancheColors.text2,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Entrée d'historique (`.tl`) : point bleu de 8 px, intitulé et date.
class const PlancheTimelineItem({
  super.key,
  required final String title,
  required final String date,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: SizedBox.square(
              dimension: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: PlancheColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                    color: PlancheColors.text,
                  ),
                ),
                Text(date, style: PlancheText.t3),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
