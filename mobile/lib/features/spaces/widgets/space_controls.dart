import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'space_style.dart';

/// Bouton plein de 40 px (rayon 20) ; en bas d'écran, utiliser [SpDock].
class const SpButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
  final bool outline = false,
  final EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 16),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fill = outline
        ? HomeColors.card
        : (danger ? HomeColors.errorFill : HomeColors.accentFill);
    final ink = outline
        ? (danger ? HomeColors.error : HomeColors.accentDark)
        : HomeColors.onAccent;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : .45,
        child: Material(
          color: fill,
          shape: StadiumBorder(
            side: outline
                ? BorderSide(color: HomeColors.control)
                : BorderSide.none,
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: padding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    if (icon != null) Icon(icon, size: 16, color: ink),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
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

/// Bouton texte sans cadre, teinte accent foncé, gras.
class const SpTextButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
  final double height = 44,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ink = danger ? HomeColors.error : HomeColors.accentDark;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                if (icon != null) Icon(icon, size: 16, color: ink),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w600,
                      color: ink,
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

/// Bouton icône nu (40 px) avec infobulle et libellé d'accessibilité.
class const SpIconButton({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback? onPressed,
  Color? color,
  final double size = 20,
  final bool boxed = false,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? HomeColors.text2;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: Container(
            width: boxed ? 40 : 44,
            height: boxed ? 40 : 44,
            alignment: Alignment.center,
            decoration: boxed
                ? BoxDecoration(
                    color: HomeColors.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: HomeColors.control),
                  )
                : null,
            child: Icon(icon, size: size, color: color),
          ),
        ),
      ),
    );
  }
}

/// Champ de recherche blanc de 40 px, filet de contrôle, rayon 10.
class const SpSearch({
  super.key,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
  required final String hint,
  final String label = 'Rechercher',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: HomeColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: HomeColors.control),
      ),
      child: Row(
        spacing: 8,
        children: [
          ExcludeSemantics(
            child: Icon(SpIcons.search, size: 18, color: HomeColors.muted),
          ),
          Expanded(
            child: Semantics(
              label: label,
              textField: true,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                maxLength: 80,
                style: TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  color: HomeColors.text,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  counterText: '',
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  hintStyle: TextStyle(color: HomeColors.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const ChipOption<T>({
  required final T value,
  required final String label,
  final int? count,
}) {}

/// Puces de catégories : 30 px, blanches à filet, la choisie teintée accent.
class const SpChips<T>({
  super.key,
  required final List<ChipOption<T>> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
  final String label = 'Catégories',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: SizedBox(
        height: MediaQuery.textScalerOf(context).scale(20).clamp(30, 64) + 2,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          itemCount: options.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (context, i) {
            final option = options[i];
            final on = option.value == selected;
            final text = option.count == null
                ? option.label
                : '${option.label} ${option.count}';
            return Semantics(
              button: true,
              selected: on,
              label: text,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(option.value),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? HomeColors.chipSelected : HomeColors.card,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: on ? HomeColors.accent : HomeColors.control,
                    ),
                  ),
                  child: Text(
                    text,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                      color: on ? HomeColors.accentDark : HomeColors.text2,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Commutateur segmenté : fond `#E9EEF0`, 2 px de marge, onglets de 32 px.
class const SpSegments<T>({
  super.key,
  required final List<(T, String)> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
  final String label = 'Affichage',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Container(
        height: 36,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: SpColors.warnTint,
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
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: value == selected
                            ? HomeColors.card
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: value == selected
                            ? Border.all(color: HomeColors.control)
                            : null,
                      ),
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 20 / 13,
                          fontWeight: value == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: value == selected
                              ? HomeColors.text
                              : HomeColors.text2,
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

class const StatusOption<T>({
  required final T value,
  required final String label,
  final int? count,
}) {}

/// Sélecteur de statut à droite du titre : bouton de 36 px, menu de lignes de
/// 44 px avec compteur et coche.
class const StatusSelect<T>({
  super.key,
  required final List<StatusOption<T>> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
  final T? neutral,
  final String label = 'Filtrer par statut',
  final double height = 36,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final current = options.firstWhere(
      (o) => o.value == selected,
      orElse: () => options.first,
    );
    final active = neutral != null && selected != neutral;
    return Semantics(
      container: true,
      label: label,
      value: current.label,
      // Par rang : un menu ignore le choix d'une valeur nulle.
      child: PopupMenuButton<int>(
        tooltip: label,
        initialValue: options.indexOf(current),
        onSelected: (index) => onSelected(options[index].value),
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        color: HomeColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: const Color(0x290B2E38),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 190, maxWidth: 280),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: HomeColors.control),
        ),
        itemBuilder: (context) => [
          for (var i = 0; i < options.length; i++)
            PopupMenuItem<int>(
              value: i,
              height: 44,
              padding: EdgeInsets.zero,
              child: _MenuLine(
                option: options[i],
                first: i == 0,
                on: options[i].value == selected,
              ),
            ),
        ],
        child: Container(
          height: height,
          constraints: const BoxConstraints(maxWidth: 168),
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: BoxDecoration(
            color: HomeColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? HomeColors.accent : HomeColors.control,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Flexible(
                child: Text(
                  current.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                    color: active ? HomeColors.accentDark : HomeColors.text,
                  ),
                ),
              ),
              Icon(
                SpIcons.chevronDown,
                size: 13,
                color: active
                    ? HomeColors.accent
                    : EgBrightness.pick(
                        const Color(0xFF5B7076),
                        EgTokens.darkTextSubtle,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _MenuLine<T>({
  required final StatusOption<T> option,
  required final bool first,
  required final bool on,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: SpColors.rule)),
        ),
        child: SizedBox(
          height: first ? 44 : 43,
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                    color: on ? HomeColors.accentDark : HomeColors.text,
                  ),
                ),
              ),
              Text(
                option.count?.toString() ?? '',
                style: TextStyle(
                  fontSize: 13,
                  color: EgBrightness.pick(
                    const Color(0xFF5B7076),
                    EgTokens.darkTextSubtle,
                  ),
                ),
              ),
              SizedBox(
                width: 18,
                child: on
                    ? Icon(SpIcons.check, size: 16, color: HomeColors.accent)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
