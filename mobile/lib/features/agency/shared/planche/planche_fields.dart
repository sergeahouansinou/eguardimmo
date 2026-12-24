import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'planche_icons.dart';
import 'planche_style.dart';

/// Groupe de champs (`.fset`) : un cadre blanc de rayon 14, un filet entre
/// chaque champ, 14 px de marge intérieure.
class const PlancheFieldGroup({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlancheColors.white,
        borderRadius: BorderRadius.circular(PlancheLayout.radius),
        border: Border.all(color: PlancheColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                const ColoredBox(
                  color: PlancheColors.line,
                  child: SizedBox(height: 1),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Champ étiqueté (`.fld`) : par défaut libellé de 122 px à gauche et saisie à
/// droite (dans un [PlancheFieldGroup]) ; [stacked] pose le libellé au-dessus
/// (zones de texte, puces, segments). Le message [error] s'affiche dessous.
class const PlancheField({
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
    final text = Text.rich(
      TextSpan(
        text: label,
        children: [
          if (required)
            const TextSpan(
              text: '\u00a0*',
              style: TextStyle(color: PlancheColors.error),
            ),
        ],
      ),
      style: stacked
          ? PlancheText.label
          : PlancheText.label.copyWith(fontSize: 13, height: 17 / 13),
    );
    final notes = <Widget>[
      if (hint != null) Text(hint!, style: PlancheText.t3),
      if (error != null)
        Semantics(
          liveRegion: true,
          child: Text(error!, style: PlancheText.error),
        ),
    ];
    final main = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [text, child],
          )
        : Row(
            spacing: 8,
            children: [
              SizedBox(width: 114, child: text),
              Expanded(child: child),
            ],
          );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: stacked ? 10 : 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: stacked ? 0 : 40),
            child: main,
          ),
          if (notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: notes,
              ),
            ),
        ],
      ),
    );
  }
}

/// Saisie de texte (`.inp`). Sans [boxed] elle est nue, souligne en bleu au
/// focus et en rouge quand [invalid] ; [boxed] donne le champ blanc cerclé de
/// 44 px. [maxLines] > 1 donne la zone de texte.
class const PlancheTextInput({
  super.key,
  final TextEditingController? controller,
  final String? hint,
  final bool invalid = false,
  final bool boxed = false,
  final int maxLines = 1,
  final int? maxLength,
  final TextInputType? keyboardType,
  final TextInputAction? textInputAction,
  final List<TextInputFormatter>? inputFormatters,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final String? semanticLabel,
  final bool obscure = false,
  final bool enabled = true,
  final String? suffix,
  final TextAlign textAlign = TextAlign.start,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final accent = invalid ? PlancheColors.error : PlancheColors.accent;
    InputBorder border(Color color, double width) => boxed
        ? OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: color, width: width),
          )
        : UnderlineInputBorder(
            borderSide: BorderSide(color: color, width: width),
          );
    final idle = invalid
        ? border(PlancheColors.error, boxed ? 1 : 2)
        : boxed
        ? border(PlancheColors.border, 1)
        : InputBorder.none;
    final multiline = maxLines > 1;
    return Semantics(
      label: semanticLabel ?? hint,
      child: TextField(
        controller: controller,
        enabled: enabled,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        keyboardType: multiline ? TextInputType.multiline : keyboardType,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        maxLines: obscure ? 1 : maxLines,
        minLines: multiline ? maxLines : 1,
        maxLength: maxLength,
        obscureText: obscure,
        textAlign: textAlign,
        style: PlancheText.bodyInput,
        cursorColor: PlancheColors.accent,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: PlancheText.bodyInput.copyWith(color: PlancheColors.muted),
          counterText: '',
          suffixText: suffix,
          suffixStyle: PlancheText.t2,
          isDense: true,
          filled: boxed,
          fillColor: PlancheColors.white,
          contentPadding: boxed
              ? EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: multiline ? 10 : 12,
                )
              : EdgeInsets.symmetric(vertical: multiline ? 2 : 13),
          enabledBorder: idle,
          disabledBorder: idle,
          border: idle,
          focusedBorder: border(accent, boxed ? 1 : 2),
          errorBorder: idle,
        ),
      ),
    );
  }
}

/// Sélecteur (`.sel`) : icône facultative, valeur ou texte indicatif, chevron.
/// Il ouvre une feuille choisie par l'écran ([onTap]). Sans [boxed] il est nu
/// (dans un [PlancheFieldGroup]).
class const PlancheSelectField({
  super.key,
  required final VoidCallback? onTap,
  final String? value,
  final String placeholder = 'Sélectionner',
  final IconData? icon,
  final Color? iconColor,
  final bool invalid = false,
  final bool boxed = false,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final empty = value == null || value!.isEmpty;
    final content = Row(
      spacing: 8,
      children: [
        if (icon != null)
          ExcludeSemantics(
            child: Icon(
              icon,
              size: 17,
              color: iconColor ?? PlancheColors.muted,
            ),
          ),
        Expanded(
          child: Text(
            empty ? placeholder : value!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: boxed ? 14 : 15,
              height: 20 / 15,
              color: empty ? PlancheColors.placeholder : PlancheColors.text,
            ),
          ),
        ),
        const ExcludeSemantics(
          child: Icon(
            PlancheIcons.chevronDown,
            size: 15,
            color: PlancheColors.muted,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      label: semanticLabel,
      value: empty ? placeholder : value,
      excludeSemantics: semanticLabel != null,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: boxed ? 40 : 46),
          padding: EdgeInsets.symmetric(horizontal: boxed ? 10 : 0),
          alignment: Alignment.center,
          decoration: boxed
              ? BoxDecoration(
                  color: PlancheColors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: invalid ? PlancheColors.error : PlancheColors.border,
                  ),
                )
              : null,
          child: content,
        ),
      ),
    );
  }
}

/// Champ de recherche (`.srch`) : blanc, 40 px, loupe de 18 px.
class const PlancheSearchField({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: PlancheColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PlancheColors.border),
      ),
      child: Row(
        spacing: 8,
        children: [
          const ExcludeSemantics(
            child: Icon(
              PlancheIcons.search,
              size: 18,
              color: PlancheColors.muted,
            ),
          ),
          Expanded(
            child: Semantics(
              textField: true,
              label: semanticLabel ?? hint,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                textInputAction: TextInputAction.search,
                style: PlancheText.bodyInput,
                cursorColor: PlancheColors.accent,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: PlancheText.bodyInput.copyWith(
                    color: PlancheColors.muted,
                  ),
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
