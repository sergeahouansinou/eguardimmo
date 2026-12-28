import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'ag_reg.dart';
import 'ag_style.dart';

/// Groupe de champs (`.fset`) : cadre blanc, rangées libellé | valeur séparées
/// par un filet.
class const AgFieldSet({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: agFrame(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius - 1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const AgRule(),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Rangée d'un groupe de champs : libellé à gauche sur 122 px, saisie à droite
/// ; [stacked] pose le libellé au-dessus (zone de texte, segments, puces).
class const AgFieldRow({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
  final String? hint,
  final bool stacked = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final caption = Text.rich(
      TextSpan(
        text: label,
        children: [
          if (required)
            TextSpan(
              text: '\u00a0*',
              style: TextStyle(color: AgC.error),
            ),
        ],
      ),
      style: AgText.label,
    );
    final tail = [
      if (error case final error?)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(error, style: AgText.error),
        )
      else if (hint case final hint?)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(hint, style: AgText.caption),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stacked) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 6),
              child: caption,
            ),
            child,
            const SizedBox(height: 6),
          ] else
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Row(
                children: [
                  SizedBox(width: 122, child: caption),
                  const SizedBox(width: 8),
                  Expanded(child: child),
                ],
              ),
            ),
          ...tail,
        ],
      ),
    );
  }
}

/// Saisie sans bordure d'un groupe de champs ; soulignée à la prise de focus,
/// en rouge si [invalid].
class const AgTextInput({
  super.key,
  required final TextEditingController controller,
  required final String placeholder,
  required final String semanticLabel,
  final bool invalid = false,
  final TextInputType? keyboardType,
  final int? maxLength,
  final int maxLines = 1,
  final ValueChanged<String>? onChanged,
  final List<TextInputFormatter>? formatters,
  final bool obscure = false,
  final Widget? suffix,
  final bool enabled = true,
  final TextCapitalization capitalization = TextCapitalization.none,
  final TextInputAction? action,
  final FocusNode? focusNode,
  final bool autofocus = false,
  final String? prefixText,
  final TextAlign textAlign = TextAlign.start,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final line = invalid ? AgC.error : AgC.accent;
    return Semantics(
      label: semanticLabel,
      textField: true,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        enabled: enabled,
        keyboardType: keyboardType,
        maxLength: maxLength,
        maxLines: maxLines,
        minLines: maxLines > 1 ? 3 : 1,
        obscureText: obscure,
        textAlign: textAlign,
        textInputAction: action,
        textCapitalization: capitalization,
        inputFormatters: formatters,
        onChanged: onChanged,
        cursorColor: AgC.accent,
        style: AgText.input,
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          hintText: placeholder,
          hintStyle: TextStyle(fontSize: 15, color: AgC.muted),
          prefixText: prefixText,
          prefixStyle: AgText.input,
          suffixIcon: suffix,
          suffixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
          contentPadding: EdgeInsets.symmetric(vertical: maxLines > 1 ? 4 : 13),
          filled: false,
          border: invalid
              ? UnderlineInputBorder(
                  borderSide: BorderSide(color: line, width: 2),
                )
              : InputBorder.none,
          enabledBorder: invalid
              ? UnderlineInputBorder(
                  borderSide: BorderSide(color: line, width: 2),
                )
              : InputBorder.none,
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: line, width: 2),
          ),
          disabledBorder: InputBorder.none,
        ),
      ),
    );
  }
}

/// Champ qui ouvre une feuille de choix : valeur (ou invite), icône à gauche
/// facultative, chevron.
class const AgPickerField({
  super.key,
  required final String semanticLabel,
  required final String? value,
  required final String placeholder,
  required final VoidCallback? onTap,
  final IconData? icon,
  final bool invalid = false,
  final IconData trailingIcon = AgIcons.chevronDown,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      value: value ?? placeholder,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          decoration: invalid
              ? BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AgC.error, width: 2),
                  ),
                )
              : null,
          child: Row(
            spacing: 8,
            children: [
              if (icon != null) Icon(icon, size: 18, color: AgC.muted),
              Expanded(
                child: Text(
                  value ?? placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: value == null
                      ? TextStyle(fontSize: 15, color: AgC.muted)
                      : AgText.input,
                ),
              ),
              Icon(trailingIcon, size: 16, color: AgC.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interrupteur de la planche : 48×28, pastille blanche de 24.
class const AgSwitch({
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
      onTap: onChanged == null ? null : () => onChanged!(!value),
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
                borderRadius: BorderRadius.circular(14),
                color: value ? AgC.accentFill : AgC.switchOff,
              ),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x4D14202A),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: SizedBox.square(dimension: 24),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne d'un groupe avec intitulé, aide et interrupteur à droite.
class const AgSwitchRow({
  super.key,
  required final String label,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  final String? description,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AgText.input),
                if (description != null)
                  Text(description!, style: AgText.caption),
              ],
            ),
          ),
          AgSwitch(value: value, onChanged: onChanged, semanticLabel: label),
        ],
      ),
    );
  }
}

/// Commutateur à plusieurs choix (`.seg`) : fond gris, choix blanc cerné.
class const AgSegments<T>({
  super.key,
  required final List<(T, String)> options,
  required final T selected,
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
          color: EgBrightness.pick(
            const Color(0xFFE9EEF0),
            EgTokens.darkBgMuted,
          ),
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
                      constraints: const BoxConstraints(minHeight: 32),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: value == selected ? AgC.card : null,
                        borderRadius: BorderRadius.circular(8),
                        border: value == selected
                            ? Border.all(color: AgC.box)
                            : null,
                      ),
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: value == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: value == selected ? AgC.text : AgC.text2,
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

/// Case à cocher des planches : carré de 22 px, coin 6, coche blanche.
class const AgCheck({super.key, required final bool checked})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: checked ? AgC.accentFill : null,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: checked ? AgC.accent : AgC.control,
          width: 1.5,
        ),
      ),
      child: checked
          ? const Icon(AgIcons.check, size: 13, color: Colors.white)
          : null,
    );
  }
}
