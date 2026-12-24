import 'package:flutter/material.dart';

import '../../../../core/media/media_paths.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../models/unit.dart';
import 'lot_controls.dart';
import 'lot_icons.dart';

/// Carte « Photos » du formulaire de modification : vignette, nombre de
/// photos enregistrées et accès à leur gestion.
class const LotPhotosCard({
  super.key,
  required final UnitSummary unit,
  required final String organization,
  required final VoidCallback onManage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = unit.photoCount;
    final cover = unit.coverPhotoId;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AgColors.white,
        borderRadius: BorderRadius.circular(AgLayout.radius),
        border: Border.all(color: AgColors.control),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 12,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox.square(
                dimension: 56,
                child: LotPhotoImage(
                  path: cover == null
                      ? null
                      : MediaPaths.unitPhoto(organization, unit.id, cover),
                  label: 'Photo du lot ${unit.reference}',
                  icon: 28,
                  cacheWidth: 160,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Photos',
                    style: AgText.of(14, 20, weight: FontWeight.w600),
                  ),
                  Text(switch (count) {
                    0 => 'Aucune photo enregistrée',
                    1 => '1 photo enregistrée',
                    _ => '$count photos enregistrées',
                  }, style: AgText.small),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: 'Gérer les photos',
              excludeSemantics: true,
              child: InkWell(
                onTap: onManage,
                borderRadius: BorderRadius.circular(18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 44,
                    minWidth: 44,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'Gérer',
                        style: AgText.of(
                          15,
                          20,
                          weight: FontWeight.w600,
                          color: AgColors.accentDark,
                          decoration: TextDecoration.underline,
                        ),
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

/// Compteur nommé de la modification : libellé à gauche, « − n + » à droite.
class const LotCounterRow({
  super.key,
  required final String label,
  required final int value,
  required final VoidCallback? onMinus,
  required final VoidCallback onPlus,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      spacing: 8,
      children: [
        Expanded(child: Text(label, style: AgText.label)),
        LotCounter(
          value: value,
          minusLabel: 'Moins : $label',
          plusLabel: 'Plus : $label',
          onMinus: onMinus,
          onPlus: onPlus,
        ),
      ],
    ),
  );
}

/// Ligne d'interrupteur de la modification : intitulé 14/20 et commutateur.
class const LotSwitchRow({
  super.key,
  required final String label,
  required final bool value,
  required final ValueChanged<bool> onChanged,
  final String? hint,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Row(
      spacing: 10,
      children: [
        if (icon != null) Icon(icon, size: 20, color: AgColors.muted),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AgText.of(14, 20, weight: FontWeight.w600)),
              if (hint != null) Text(hint!, style: AgText.small),
            ],
          ),
        ),
        LotSwitch(value: value, label: label, onChanged: onChanged),
      ],
    ),
  );
}

/// Remarque discrète : icône d'information puis texte de 12 px.
class const LotNote(final String text, {super.key, final bool error = false})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: error,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Icon(
          error ? LotIcons.alert : AgIcons.info,
          size: 14,
          color: error ? AgColors.error : AgColors.muted,
        ),
        Expanded(
          child: Text(
            text,
            style: AgText.of(
              12,
              16,
              color: error ? AgColors.error : AgColors.muted,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Titre de section des formulaires de lot.
class const LotFormTitle(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Semantics(header: true, child: Text(text, style: AgText.section)),
  );
}
