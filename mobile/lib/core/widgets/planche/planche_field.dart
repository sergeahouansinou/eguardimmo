import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'planche_field_frame.dart';
import 'planche_field_group.dart';
import 'planche_icon_button.dart';
import 'planche_icons.dart';
import 'planche_style.dart';

/// Champ de saisie `.fld` : libellé (astérisque si `isRequired`), saisie de
/// 15 px, bordure teal au focus, bordure et message `.err` en erreur.
/// `obscure` en fait un champ mot de passe avec l'œil, `multiline` un
/// `textarea` de 96 px (64 px dans un [PlancheFieldGroup]). `inputStyle` et
/// `textAlign` donnent le champ de code (`.inp.code`, 22/28 centré). Avec `revealed`
/// et `onToggleReveal`, un seul œil commande plusieurs champs ; `showReveal`
/// faux le retire des autres.
class const PlancheField({
  super.key,
  required final String label,
  required final String placeholder,
  final TextEditingController? controller,
  final bool isRequired = false,
  final String? error,
  final String? helper,
  final IconData? icon,
  final bool obscure = false,
  final bool? revealed,
  final VoidCallback? onToggleReveal,
  final bool showReveal = true,
  final bool autocorrect = true,
  final TextStyle? inputStyle,
  final TextAlign textAlign = TextAlign.start,
  final bool multiline = false,
  final TextInputType? keyboardType,
  final TextInputAction? textInputAction,
  final TextCapitalization textCapitalization = TextCapitalization.none,
  final Iterable<String>? autofillHints,
  final List<TextInputFormatter>? inputFormatters,
  final int? maxLength,
  final bool enabled = true,
  final bool readOnly = false,
  final bool autofocus = false,
  final FocusNode? focusNode,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
}) extends StatefulWidget {
  @override
  State<PlancheField> createState() => _PlancheFieldState();
}

class _PlancheFieldState() extends State<PlancheField> {
  late final FocusNode _node = widget.focusNode ?? FocusNode();
  bool _hidden = true;

  @override
  void dispose() {
    if (widget.focusNode == null) _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inGroup = PlancheFieldGroup.contains(context);
    final password = widget.obscure;
    final shown = widget.revealed ?? !_hidden;
    final hidden = password && !shown;
    final style =
        widget.inputStyle ??
        PlancheText.input.copyWith(fontSize: password && inGroup ? 14 : 15);
    final invalid = widget.error != null;
    return ListenableBuilder(
      listenable: _node,
      builder: (context, _) => PlancheFieldFrame(
        label: widget.label,
        isRequired: widget.isRequired,
        focused: _node.hasFocus,
        error: widget.error,
        helper: widget.helper,
        multiline: widget.multiline,
        icon: widget.icon,
        onTap: widget.enabled ? _node.requestFocus : null,
        trailing: password && widget.showReveal
            ? PlancheIconButton(
                icon: shown ? PlancheIcons.eyeSlash : PlancheIcons.eye,
                label: shown
                    ? 'Masquer le mot de passe'
                    : 'Afficher le mot de passe',
                onPressed:
                    widget.onToggleReveal ??
                    () => setState(() => _hidden = !_hidden),
                iconSize: 18,
              )
            : null,
        input: Semantics(
          label: widget.label,
          validationResult: invalid
              ? SemanticsValidationResult.invalid
              : SemanticsValidationResult.none,
          child: TextField(
            controller: widget.controller,
            focusNode: _node,
            enabled: widget.enabled,
            readOnly: widget.readOnly,
            autofocus: widget.autofocus,
            obscureText: hidden,
            enableSuggestions: !password && widget.autocorrect,
            autocorrect: !password && widget.autocorrect,
            keyboardType: widget.multiline
                ? TextInputType.multiline
                : widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            autofillHints: widget.autofillHints,
            inputFormatters: widget.inputFormatters,
            maxLength: widget.maxLength,
            minLines: widget.multiline ? 3 : 1,
            maxLines: widget.multiline ? null : 1,
            style: style,
            textAlign: widget.textAlign,
            cursorColor: PlancheColors.accent,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            decoration: InputDecoration(
              isCollapsed: true,
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              counterText: '',
              semanticCounterText: '',
              contentPadding: EdgeInsets.symmetric(
                vertical: widget.multiline ? 0 : 12,
              ),
              hintText: widget.placeholder,
              hintStyle: style.copyWith(color: PlancheColors.muted),
            ),
          ),
        ),
      ),
    );
  }
}
