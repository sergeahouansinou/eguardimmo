import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';

/// Titre de section de la fiche (13/18, 600) avec une action facultative.
class const LotSectionTitle(
  final String text, {
  super.key,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: AgText.of(13, 18, weight: FontWeight.w600),
            ),
          ),
        ),
        if (trailing != null) Flexible(child: trailing!),
      ],
    ),
  );
}

/// Lien texte souligné de la fiche (15, 600, accent foncé), zone de 44 px.
class const LotTextLink({
  super.key,
  required final String label,
  required final VoidCallback? onTap,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (icon != null)
                Icon(icon, size: 18, color: AgColors.accentDark),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AgText.of(
                    15,
                    20,
                    weight: FontWeight.w600,
                    color: AgColors.accentDark,
                    decoration: TextDecoration.underline,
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

/// Chiffre clé : libellé 11 en gris au-dessus d'une valeur 18/24.
class const LotFactCell({
  super.key,
  required final String label,
  required final String value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: AgColors.surface,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(label, style: AgText.of(11, 14, color: AgColors.muted)),
        Text(value, style: AgText.of(18, 24, weight: FontWeight.w600)),
      ],
    ),
  );
}

/// Puce de lecture seule (étiquette) : 30 px, fond blanc, filet fin.
class const LotTagChip(final String label, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 30,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: AgColors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: AgColors.control),
    ),
    child: Center(
      widthFactor: 1,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgText.of(
          13,
          18,
          weight: FontWeight.w500,
          color: AgColors.text2,
        ),
      ),
    ),
  );
}

/// Ligne « libellé grisé / valeur en gras alignée à droite ».
class const LotFactLine({
  super.key,
  required final String label,
  required final String value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 8,
      children: [
        Flexible(
          child: Text(label, style: AgText.of(13, 18, color: AgColors.muted)),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AgText.of(13, 18, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
