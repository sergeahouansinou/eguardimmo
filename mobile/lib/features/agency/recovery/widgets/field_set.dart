import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import 'framed.dart';

/// Groupe de champs de la planche : un cadre, un filet entre deux champs.
class const FieldSet({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FramedBox(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

class const _Label({required final String text, required final bool required})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = Theme.of(context).textTheme.labelMedium!
        .copyWith(color: p.textMuted);
    return Text.rich(
      TextSpan(
        text: text,
        style: style,
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: style.copyWith(color: p.onDangerSoft),
            ),
        ],
      ),
    );
  }
}

/// Champ à libellé au-dessus (pastilles, zone de texte, interrupteur).
class const FieldBlock({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        _Label(text: label, required: required),
        child,
      ],
    ),
  );
}

/// Champ à libellé à gauche et saisie à droite ; le libellé passe au-dessus
/// quand l'écran est étroit ou le texte agrandi.
class const FieldInline({
  super.key,
  required final String label,
  required final Widget child,
  final bool required = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = scale > 1.3 || constraints.maxWidth < 300;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.xs),
                      _Label(text: label, required: required),
                      child,
                    ],
                  )
                : Row(
                    children: [
                      SizedBox(
                        width: 122,
                        child: _Label(text: label, required: required),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: child),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

/// Saisie sans bordure posée dans un champ du groupe ; un trait rouge souligne
/// la valeur refusée.
class const FieldText({
  super.key,
  required final TextEditingController controller,
  required final String placeholder,
  required final int maxLength,
  final int maxLines = 1,
  final bool invalid = false,
  final ValueChanged<String>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = Theme.of(context).textTheme.bodyLarge!;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: invalid
            ? Border(bottom: BorderSide(color: p.onDangerSoft, width: 2))
            : null,
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLength: maxLength,
        maxLines: maxLines,
        minLines: maxLines > 1 ? 3 : null,
        style: style,
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          counterText: '',
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          hintText: placeholder,
          hintStyle: style.copyWith(color: p.textSubtle),
        ),
      ),
    );
  }
}

/// Défilement horizontal d'une rangée de pastilles.
class const PillScroller({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(spacing: 6, children: children),
  );
}

class const FieldError({super.key, required final String message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodySmall!
          .copyWith(color: context.palette.onDangerSoft),
    ),
  );
}
