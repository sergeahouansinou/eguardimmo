import 'package:flutter/material.dart';

import 'planche_badge.dart';
import 'planche_icons.dart';
import 'planche_style.dart';

/// Interrupteur de la maquette (`.sw`) : piste de 48×28, pouce blanc de 24.
class const PlancheSwitch({
  super.key,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  required final String semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SizedBox(
          width: 48,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 48,
              height: 28,
              padding: const EdgeInsets.all(2),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value
                    ? PlancheColors.accentFill
                    : PlancheColors.switchOff,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x4D14202A),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne libellé + interrupteur (`.row` avec `.sw`) de 44 px minimum.
class const PlancheSwitchRow({
  super.key,
  required final String label,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  final String? hint,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: PlancheText.body),
                if (hint != null) Text(hint!, style: PlancheText.t2),
              ],
            ),
          ),
          PlancheSwitch(
            value: value,
            onChanged: onChanged,
            semanticLabel: label,
          ),
        ],
      ),
    );
  }
}

/// Case à cocher (`.chk`) : carré de 22 px à coins de 6, plein quand cochée.
class const PlancheCheck({
  super.key,
  required final bool value,
  final ValueChanged<bool>? onChanged,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: value ? PlancheColors.accentFill : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: value ? PlancheColors.accent : PlancheColors.control,
          width: 1.5,
        ),
      ),
      child: value
          ? const Icon(PlancheIcons.check, size: 14, color: Colors.white)
          : null,
    );
    if (onChanged == null) return ExcludeSemantics(child: box);
    return Semantics(
      checked: value,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged!(!value),
        child: SizedBox.square(dimension: 44, child: Center(child: box)),
      ),
    );
  }
}

/// Commutateur segmenté (`.seg`) : piste grise, segment actif blanc cerclé.
/// Les segments se partagent la largeur ; le texte rétrécit plutôt que de
/// déborder.
class const PlancheSegments<T>({
  super.key,
  required final List<(T, String)> options,
  required final T? selected,
  required final ValueChanged<T> onSelected,
  required final String semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: PlancheColors.warnTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          spacing: 2,
          children: [
            for (final (value, label) in options)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == selected,
                  label: label,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(value),
                    child: Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: value == selected
                            ? PlancheColors.card
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: value == selected
                            ? Border.all(color: PlancheColors.border)
                            : null,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 13,
                            height: 18 / 13,
                            fontWeight: value == selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: value == selected
                                ? PlancheColors.text
                                : PlancheColors.text2,
                          ),
                        ),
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

/// Puce (`.chip`) : capsule de 30 px, blanche cerclée ; choisie elle devient
/// bleu pâle à bord bleu (rouge pour le ton `danger`).
class const PlancheChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
  final PlancheTone tone = PlancheTone.info,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final danger = tone == PlancheTone.danger;
    final accent = danger ? PlancheColors.error : PlancheColors.accent;
    final foreground = selected
        ? (danger ? PlancheColors.error : PlancheColors.accentDark)
        : danger
        ? PlancheColors.error
        : tone == PlancheTone.warning
        ? PlancheColors.warnDark
        : PlancheColors.text2;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: selected && !danger
                    ? PlancheColors.accentSoft
                    : PlancheColors.card,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: selected ? accent : PlancheColors.border,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  final text = Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: foreground,
                    ),
                  );
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      if (icon != null) Icon(icon, size: 15, color: foreground),
                      box.hasBoundedWidth ? Flexible(child: text) : text,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rangée de puces à défilement horizontal (`.cr`, `.fb`) ; [wrap] pour
/// les passer à la ligne dans un formulaire (`.wrap`).
class const PlancheChipRow({
  super.key,
  required final List<Widget> chips,
  final bool wrap = false,
  final EdgeInsetsGeometry padding = EdgeInsets.zero,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (wrap) {
      return Padding(
        padding: padding,
        child: Wrap(spacing: 8, runSpacing: 0, children: chips),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(spacing: 8, children: chips),
    );
  }
}

/// Onglets de section (`.tbs`) : parts égales de 44 px, filet dessous et
/// soulignement bleu sous l'onglet choisi.
class const PlancheTabs({
  super.key,
  required final List<String> labels,
  required final int selectedIndex,
  required final ValueChanged<int> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: PlancheColors.hairline)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selectedIndex,
                label: labels[i],
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => onChanged(i),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 14,
                                height: 20 / 14,
                                fontWeight: i == selectedIndex
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: i == selectedIndex
                                    ? PlancheColors.text
                                    : PlancheColors.muted,
                              ),
                            ),
                          ),
                        ),
                        if (i == selectedIndex)
                          const Positioned(
                            left: 8,
                            right: 8,
                            bottom: 0,
                            child: SizedBox(
                              height: 2,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: PlancheColors.accentFill,
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Barre d'étapes (`.steps`) : [count] traits de 4 px, les [current] premiers
/// en bleu.
class const PlancheSteps({
  super.key,
  required final int count,
  required final int current,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? 'Étape $current sur $count',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          spacing: 4,
          children: [
            for (var i = 0; i < count; i++)
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < current
                        ? PlancheColors.accentFill
                        : PlancheColors.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Jauge fine (`.pg`) : piste bleu pâle de 6 px, remplissage de [value] (0 à 1).
class const PlancheProgress({
  super.key,
  required final double value,
  required final String semanticLabel,
  final double height = 6,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: SizedBox(
          height: height,
          child: ColoredBox(
            color: PlancheColors.accentTint,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: value.clamp(0, 1),
                heightFactor: 1,
                child: ColoredBox(color: PlancheColors.accent),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
