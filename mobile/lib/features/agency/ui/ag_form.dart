import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ag_icons.dart';
import 'ag_style.dart';

/// Groupe de champs : un cadre blanc, un filet entre les lignes.
class const AgFormGroup({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AgColors.card,
      borderRadius: BorderRadius.circular(AgLayout.radius),
      border: Border.all(color: AgColors.control),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AgLayout.radius - 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                SizedBox(
                  height: 1,
                  child: ColoredBox(color: AgColors.hairline),
                ),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

class const AgFieldLabel({
  super.key,
  required final String text,
  final bool required = false,
  final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: text,
      style: style ?? AgText.label,
      children: [
        if (required)
          TextSpan(
            text: ' *',
            style: TextStyle(color: AgColors.error),
          ),
      ],
    ),
  );
}

/// Ligne de champ : libellé sur 122 px puis la saisie, message d'erreur dessous.
class const AgFieldRow({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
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
                child: AgFieldLabel(text: label, required: required),
              ),
              Expanded(child: child),
            ],
          ),
        ),
        if (error != null) AgFieldError(message: error!),
      ],
    ),
  );
}

class const AgFieldError({super.key, required final String message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(message, style: AgText.of(12, 16, color: AgColors.error)),
  );
}

/// Saisie sans bordure des groupes de champs : le focus et l'erreur se lisent
/// par un filet de 2 px sous le texte.
class const AgInlineInput({
  super.key,
  final TextEditingController? controller,
  final String? hint,
  final TextInputType? keyboardType,
  final List<TextInputFormatter>? inputFormatters,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final bool invalid = false,
  final int maxLines = 1,
  final TextInputAction? textInputAction,
  final String? semanticLabel,
  final double height = 46,
  final bool enabled = true,
}) extends StatefulWidget {
  @override
  State<AgInlineInput> createState() => _AgInlineInputState();
}

class _AgInlineInputState() extends State<AgInlineInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final underline = widget.invalid
        ? AgColors.error
        : _focus.hasFocus
        ? AgColors.accent
        : null;
    return Container(
      constraints: BoxConstraints(minHeight: widget.height),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: underline == null
            ? null
            : Border(bottom: BorderSide(color: underline, width: 2)),
      ),
      child: Semantics(
        label: widget.semanticLabel,
        textField: true,
        child: TextField(
          controller: widget.controller,
          focusNode: _focus,
          enabled: widget.enabled,
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          textInputAction: widget.textInputAction,
          maxLines: widget.maxLines,
          style: AgText.of(15, 20),
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            filled: false,
            hintText: widget.hint,
            hintStyle: AgText.of(15, 20, color: AgColors.muted),
            contentPadding: const EdgeInsets.symmetric(vertical: 2),
          ),
        ),
      ),
    );
  }
}

/// Deux champs côte à côte (code postal, ville) : libellé de 11 px au-dessus,
/// filet vertical entre les deux.
class const AgSplitFields({
  super.key,
  required final Widget left,
  required final Widget right,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: left),
        SizedBox(width: 1, child: ColoredBox(color: AgColors.hairline)),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: right,
          ),
        ),
      ],
    ),
  );
}

class const AgSplitField({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AgFieldLabel(
            text: label,
            required: required,
            style: AgText.of(
              11,
              14,
              weight: FontWeight.w500,
              color: AgColors.muted,
            ),
          ),
          child,
        ],
      ),
    ),
  );
}

/// Valeur choisie dans une feuille : icône, texte, chevron.
class const AgSelectValue({
  super.key,
  required final String text,
  required final VoidCallback? onTap,
  final IconData? icon,
  final bool placeholder = false,
  final IconData chevron = AgIcons.chevron,
  final double minHeight = 46,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: text,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Row(
          spacing: 8,
          children: [
            if (icon != null) Icon(icon, size: 18, color: AgColors.accent),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgText.of(
                  14,
                  20,
                  color: placeholder ? AgColors.muted : AgColors.text,
                ),
              ),
            ),
            Icon(chevron, size: 16, color: AgColors.muted),
          ],
        ),
      ),
    ),
  );
}

/// Champ à choix exclusif : libellé puis commutateur segmenté pleine largeur.
class const AgFieldBlock({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        AgFieldLabel(text: label, required: required),
        child,
        if (error != null)
          Text(error!, style: AgText.of(12, 16, color: AgColors.error)),
      ],
    ),
  );
}

/// Bandeau d'information : filet, rayon 12, icône puis texte de 12 px.
class const AgInfoBanner({
  super.key,
  required final String text,
  final IconData icon = AgIcons.info,
  Color? ink,
  final Color? background,
  final Color? border,
}) extends StatelessWidget {
  final Color? _ink = ink;
  Color get ink => _ink ?? AgColors.accentDark;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: background ?? AgColors.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border ?? AgColors.control),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Icon(icon, size: 16, color: ink),
        Expanded(
          child: Text(text, style: AgText.of(12, 16, color: AgColors.text2)),
        ),
      ],
    ),
  );
}

/// Barre d'accélération des formulaires : cellules égales séparées par un filet.
class const AgQuickActions({
  super.key,
  required final List<AgQuickAction> actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AgColors.card,
      borderRadius: BorderRadius.circular(AgLayout.radius),
      border: Border.all(color: AgColors.control),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AgLayout.radius - 1),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0)
                SizedBox(width: 1, child: ColoredBox(color: AgColors.hairline)),
              Expanded(child: actions[i]),
            ],
          ],
        ),
      ),
    ),
  );
}

class const AgQuickAction({
  super.key,
  required final String label,
  required final IconData icon,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            Icon(icon, size: 21, color: AgColors.accentDark),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AgText.of(
                12,
                14,
                weight: FontWeight.w600,
                color: AgColors.accentDark,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Lien « Ajouter des détails · N champs facultatifs » : bouton texte souligné
/// précédé d'un rond plus.
class const AgDisclosureLink({
  super.key,
  required final String label,
  required final VoidCallback onPressed,
  final IconData icon = AgIcons.add,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Icon(icon, size: 18, color: AgColors.accentDark),
              Flexible(child: Text(label, style: AgText.link)),
            ],
          ),
        ),
      ),
    ),
  );
}
