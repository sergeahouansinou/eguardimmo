import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'public_style.dart';

/// Liste de la maquette (`.reg`) : un seul cadre fin blanc, rayon 14, et un
/// filet entre deux lignes.
class const PublicRegister({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PublicLayout.radius),
        border: Border.all(color: PublicColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PublicLayout.radius - 1),
        child: Material(
          color: HomeColors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0)
                  const SizedBox(
                    height: 1,
                    child: ColoredBox(color: PublicColors.line),
                  ),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Titre de section (`.sech`) : intitulé, filet qui s'étire et, à droite,
/// un contrôle facultatif.
class const PublicSectionTitle({
  super.key,
  required final String title,
  final Widget? trailing,
  final bool rule = true,
  final double minHeight = 26,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        spacing: 12,
        children: [
          Flexible(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.text,
                ),
              ),
            ),
          ),
          Expanded(
            child: rule
                ? const SizedBox(
                    height: 1,
                    child: ColoredBox(color: PublicColors.line),
                  )
                : const SizedBox.shrink(),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
