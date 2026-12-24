import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'kit_style.dart';

/// Groupe de champs (.fset) : cadre blanc, une ligne libellé | saisie par champ,
/// filet entre deux lignes.
class const KitFieldGroup({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: KitColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: KitColors.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Ligne de champ : libellé de 122 px à gauche, saisie à droite ; le message
/// d'erreur passe en dessous sur toute la largeur.
class const KitFieldRow({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
  final String? help,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              spacing: 8,
              children: [
                SizedBox(
                  width: 122,
                  child: KitLabel(label, required: required),
                ),
                Expanded(child: child),
              ],
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(error!, style: KitText.error),
            )
          else if (help != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(help!, style: KitText.tiny),
            ),
        ],
      ),
    );
  }
}

/// Champ à libellé au-dessus (liste de choix, segments, longs textes).
class const KitFieldColumn({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          KitLabel(label, required: required),
          child,
          if (error != null) Text(error!, style: KitText.error),
        ],
      ),
    );
  }
}

/// Deux champs côte à côte, libellé de 11 px au-dessus de la saisie.
class const KitFieldPair({
  super.key,
  required final String leftLabel,
  required final Widget left,
  required final String rightLabel,
  required final Widget right,
  final bool leftRequired = false,
  final bool rightRequired = false,
  final String? leftError,
  final String? rightError,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget cell(String label, Widget child, bool required, String? error) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KitLabel(label, required: required, small: true),
              SizedBox(height: 26, child: child),
              if (error != null) Text(error, style: KitText.error),
            ],
          ),
        );
    return IntrinsicHeight(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: cell(leftLabel, left, leftRequired, leftError)),
            const VerticalDivider(
              width: 13,
              thickness: 1,
              color: KitColors.line,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 0),
                child: cell(rightLabel, right, rightRequired, rightError),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const KitLabel(
  final String text, {
  super.key,
  final bool required = false,
  final bool small = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = small ? KitText.tiny : KitText.label;
    return Text.rich(
      TextSpan(
        text: text,
        style: style,
        children: [
          if (required)
            const TextSpan(
              text: '\u00a0*',
              style: TextStyle(color: KitColors.error),
            ),
        ],
      ),
    );
  }
}

/// Saisie sans cadre d'un champ de groupe : 15 px, soulignement d'accent au
/// focus, rouge si invalide.
class const KitTextField({
  super.key,
  required final TextEditingController controller,
  final String? hint,
  final bool invalid = false,
  final TextInputType? keyboardType,
  final List<TextInputFormatter>? inputFormatters,
  final ValueChanged<String>? onChanged,
  final int maxLines = 1,
  final int? maxLength,
  final bool obscure = false,
  final String? semanticLabel,
  final TextInputAction? textInputAction,
  final TextCapitalization capitalization = TextCapitalization.none,
  final bool readOnly = false,
  final Widget? suffix,
}) extends StatefulWidget {
  @override
  State<KitTextField> createState() => _KitTextFieldState();
}

class _KitTextFieldState() extends State<KitTextField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _focus
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.invalid
        ? KitColors.error
        : _focus.hasFocus
        ? KitColors.accent
        : Colors.transparent;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: line, width: 2)),
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        keyboardType: widget.keyboardType,
        inputFormatters: widget.inputFormatters,
        onChanged: widget.onChanged,
        maxLines: widget.maxLines,
        minLines: widget.maxLines > 1 ? widget.maxLines : null,
        maxLength: widget.maxLength,
        obscureText: widget.obscure,
        readOnly: widget.readOnly,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.capitalization,
        cursorColor: KitColors.accent,
        style: KitText.body,
        decoration: InputDecoration(
          hintText: widget.hint,
          semanticCounterText: '',
          counterText: '',
          isDense: true,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            vertical: widget.maxLines > 1 ? 8 : 13,
          ),
          hintStyle: KitText.body.copyWith(color: KitColors.muted),
          suffixIcon: widget.suffix,
          suffixIconConstraints: const BoxConstraints(minHeight: 32),
        ),
      ),
    );
  }
}

/// Saisie encadrée autonome (.inp) : 44 px, fond blanc, filet de contrôle.
class const KitInput({
  super.key,
  required final TextEditingController controller,
  final String? hint,
  final String? semanticLabel,
  final bool invalid = false,
  final TextInputType? keyboardType,
  final List<TextInputFormatter>? inputFormatters,
  final ValueChanged<String>? onChanged,
  final int maxLines = 1,
  final int? maxLength,
  final TextCapitalization capitalization = TextCapitalization.none,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? hint,
      container: true,
      child: Container(
        constraints: BoxConstraints(minHeight: maxLines > 1 ? 96 : 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: KitColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: invalid ? KitColors.error : KitColors.border,
          ),
        ),
        alignment: maxLines > 1 ? Alignment.topLeft : Alignment.center,
        child: TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          maxLines: maxLines,
          maxLength: maxLength,
          textCapitalization: capitalization,
          cursorColor: KitColors.accent,
          style: KitText.body,
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            semanticCounterText: '',
            isDense: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(
              vertical: maxLines > 1 ? 10 : 12,
            ),
            hintStyle: KitText.body.copyWith(color: KitColors.muted),
          ),
        ),
      ),
    );
  }
}

/// Champ de choix d'un groupe : valeur ou invite et chevron, ouvre une feuille.
class const KitPickField({
  super.key,
  required final String? value,
  required final String placeholder,
  required final VoidCallback? onTap,
  final bool invalid = false,
  final IconData trailing = KitIcons.chevronDown,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final filled = value != null && value!.isNotEmpty;
    return Semantics(
      button: true,
      label: semanticLabel,
      value: filled ? value : null,
      excludeSemantics: semanticLabel != null,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: invalid ? KitColors.error : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: SizedBox(
            height: 46,
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    filled ? value! : placeholder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KitText.body.copyWith(
                      color: filled ? KitColors.text : KitColors.muted,
                    ),
                  ),
                ),
                Icon(trailing, size: 16, color: KitColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
