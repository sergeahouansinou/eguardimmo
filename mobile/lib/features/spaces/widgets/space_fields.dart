import 'package:flutter/material.dart';

import 'space_style.dart';

/// Bloc de champs des formulaires : blanc, filet, rayon 14, marges de 14.
class const SpFieldSet({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: HomeColors.white,
        border: Border.all(color: SpColors.rule),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const SizedBox(
                height: 1,
                child: ColoredBox(color: SpColors.line),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Un champ : libellé de 13 px (étoile si requis), contenu, erreur ou aide.
class const SpField({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
  final String? error,
  final String? help,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              children: [
                if (required)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: HomeColors.error),
                  ),
              ],
            ),
            style: const TextStyle(
              fontSize: 13,
              height: 17 / 13,
              fontWeight: FontWeight.w500,
              color: HomeColors.text2,
            ),
          ),
          child,
          if (error != null || help != null || trailing != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: error != null
                      ? Semantics(
                          liveRegion: true,
                          child: Text(
                            error!,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              color: HomeColors.error,
                            ),
                          ),
                        )
                      : help != null
                      ? Text(help!, style: SpText.tiny)
                      : const SizedBox.shrink(),
                ),
                ?trailing,
              ],
            ),
        ],
      ),
    );
  }
}

/// Saisie sans cadre à l'intérieur d'un [SpField].
class const SpInput({
  super.key,
  required final TextEditingController controller,
  required final String hint,
  final int maxLength = 200,
  final int minLines = 1,
  final int maxLines = 1,
  final bool invalid = false,
  final ValueChanged<String>? onChanged,
  final TextInputAction? action,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLength: maxLength,
        minLines: minLines,
        maxLines: maxLines,
        textInputAction: action,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(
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
          errorBorder: InputBorder.none,
          contentPadding: EdgeInsets.zero,
          hintStyle: const TextStyle(color: HomeColors.muted),
          errorText: invalid ? '' : null,
          errorStyle: const TextStyle(height: 0, fontSize: 0),
        ),
      ),
    );
  }
}

/// Sélecteur qui ouvre une feuille : icône, valeur, chevron.
class const SpSelectField({
  super.key,
  required final String value,
  required final VoidCallback onTap,
  final IconData? icon,
  final Color iconColor = HomeColors.muted,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            spacing: 8,
            children: [
              if (icon != null) Icon(icon, size: 16, color: iconColor),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    color: HomeColors.text,
                  ),
                ),
              ),
              const Icon(
                SpIcons.chevronDown,
                size: 16,
                color: HomeColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
