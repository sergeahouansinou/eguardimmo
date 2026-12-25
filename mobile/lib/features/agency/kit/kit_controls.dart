import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'kit_style.dart';

/// Commutateur segmenté (.seg) de 2 à 4 choix : fond neutre, choix en blanc.
class const KitSegments<T>({
  super.key,
  required final List<(T, String)> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: KitColors.segment,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          spacing: 2,
          children: [
            for (final (value, text) in options)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == selected,
                  label: text,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(value),
                    child: Container(
                      height: 32,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: value == selected
                            ? KitColors.card
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: value == selected
                            ? Border.all(color: KitColors.border)
                            : null,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: value == selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: value == selected
                                ? KitColors.text
                                : KitColors.text2,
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

/// Interrupteur (.sw) : piste de 48×28, pastille blanche de 24.
class const KitSwitch({
  super.key,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: label,
      enabled: onChanged != null,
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
                color: value ? KitColors.accentFill : KitColors.toggleOff,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: KitColors.onAccent,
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

/// Ligne d'interrupteur (.swr) : icône, titre, détail, interrupteur.
class const KitSwitchRow({
  super.key,
  required final String title,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  final String? subtitle,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        if (icon != null) Icon(icon, size: 22, color: KitColors.accent),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: KitText.title.copyWith(fontSize: 13, height: 18 / 13),
              ),
              if (subtitle != null) Text(subtitle!, style: KitText.tiny),
            ],
          ),
        ),
        KitSwitch(value: value, onChanged: onChanged, label: title),
      ],
    );
  }
}

/// Case à cocher (.chk) de 22 px.
class const KitCheckRow({
  super.key,
  required final String label,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: label,
      enabled: onChanged != null,
      excludeSemantics: true,
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: value ? KitColors.accentFill : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: value ? KitColors.accent : KitColors.control,
                    width: 1.5,
                  ),
                ),
                child: value
                    ? const Icon(
                        KitIcons.check,
                        size: 14,
                        color: KitColors.onAccent,
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  label,
                  style: KitText.title.copyWith(fontSize: 13, height: 18 / 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recherche (.srch) : champ blanc de 40 px, loupe à gauche.
class const KitSearchField({
  super.key,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
  required final String hint,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: KitColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: KitColors.border),
      ),
      child: Row(
        spacing: 8,
        children: [
          ExcludeSemantics(
            child: Icon(KitIcons.search, size: 18, color: KitColors.muted),
          ),
          Expanded(
            child: Semantics(
              label: semanticLabel ?? hint,
              textField: true,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                cursorColor: KitColors.accent,
                style: KitText.body,
                decoration: InputDecoration(
                  hintText: hint,
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  hintStyle: KitText.body.copyWith(color: KitColors.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Option d'un [KitStatusSelect] : libellé et effectif.
class const KitSelectOption({required final String label, final int? count});

/// Sélecteur de statut (.stf) à droite de la recherche : bouton de 40 px,
/// menu blanc de rayon 14 avec effectifs et coche du choix courant.
class const KitStatusSelect({
  super.key,
  required final List<KitSelectOption> options,
  required final int selected,
  required final ValueChanged<int> onSelected,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final active = selected > 0;
    return Semantics(
      container: true,
      label: label,
      value: options[selected].label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 140),
        child: PopupMenuButton<int>(
          tooltip: label,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
          color: KitColors.card,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          constraints: const BoxConstraints(minWidth: 190, maxWidth: 280),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: KitColors.border),
          ),
          onSelected: onSelected,
          itemBuilder: (context) => [
            for (var i = 0; i < options.length; i++)
              PopupMenuItem<int>(
                value: i,
                height: 44,
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        options[i].label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: i == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: i == selected
                              ? KitColors.accentDark
                              : KitColors.text,
                        ),
                      ),
                    ),
                    if (options[i].count != null)
                      Text(
                        '${options[i].count}',
                        style: TextStyle(
                          fontSize: 13,
                          color: EgBrightness.pick(
                            const Color(0xFF5B7076),
                            EgTokens.darkTextSubtle,
                          ),
                        ),
                      ),
                    Icon(
                      KitIcons.check,
                      size: 16,
                      color: i == selected
                          ? KitColors.accent
                          : Colors.transparent,
                    ),
                  ],
                ),
              ),
          ],
          child: Container(
            height: 40,
            padding: const EdgeInsets.only(left: 12, right: 8),
            decoration: BoxDecoration(
              color: KitColors.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: active ? KitColors.accent : KitColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    options[selected].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: active ? KitColors.accentDark : KitColors.text,
                    ),
                  ),
                ),
                Icon(
                  KitIcons.chevronDown,
                  size: 13,
                  color: active
                      ? KitColors.accent
                      : EgBrightness.pick(
                          const Color(0xFF5B7076),
                          EgTokens.darkTextSubtle,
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

/// Barre « Remplir plus vite » (.xp) : actions d'accélération et message d'annulation.
class const KitQuickFill({
  super.key,
  required final List<(IconData, String, VoidCallback)> actions,
  final String? message,
  final VoidCallback? onUndo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: KitColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0)
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: KitColors.line,
                    ),
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: actions[i].$2,
                      excludeSemantics: true,
                      child: InkWell(
                        onTap: actions[i].$3,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 62),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              spacing: 4,
                              children: [
                                Icon(
                                  actions[i].$1,
                                  size: 21,
                                  color: KitColors.accentDark,
                                ),
                                Text(
                                  actions[i].$2,
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 14 / 12,
                                    fontWeight: FontWeight.w600,
                                    color: KitColors.accentDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (message != null)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: KitColors.line)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    Icon(KitIcons.undo, size: 16, color: KitColors.okDark),
                    Expanded(
                      child: Text(
                        message!,
                        style: KitText.sub.copyWith(color: KitColors.text2),
                      ),
                    ),
                    if (onUndo != null)
                      InkWell(
                        onTap: onUndo,
                        child: SizedBox(
                          height: 32,
                          child: Center(
                            child: Text(
                              'Annuler',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: KitColors.accentDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
