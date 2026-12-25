import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../viewmodels/property_wizard_viewmodel.dart';
import 'lot_icons.dart';

/// État de chaque enregistrement après un échec partiel : ce qui est déjà
/// créé ne sera pas recréé au nouvel essai.
class const WizardProgress({
  super.key,
  required final List<WizardStage> stages,
  required final Set<WizardStage> completed,
  required final WizardFailure failure,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: EgBrightness.pick(const Color(0xFFFDF1F0), EgTokens.darkDangerBg),
      borderRadius: BorderRadius.circular(AgLayout.radius),
      border: Border.all(color: AgColors.error),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          failure.message,
          style: AgText.of(
            13,
            18,
            weight: FontWeight.w600,
            color: AgColors.error,
          ),
        ),
        for (final stage in stages)
          Row(
            spacing: 8,
            children: [
              Icon(
                completed.contains(stage)
                    ? AgIcons.check
                    : stage == failure.stage
                    ? LotIcons.alert
                    : AgIcons.chevron,
                size: 16,
                color: completed.contains(stage)
                    ? AgColors.accent
                    : stage == failure.stage
                    ? AgColors.error
                    : AgColors.muted,
              ),
              Expanded(
                child: Text(
                  '${_label(stage)} : ${completed.contains(stage)
                      ? 'enregistré'
                      : stage == failure.stage
                      ? 'échec'
                      : 'en attente'}',
                  style: AgText.of(13, 18),
                ),
              ),
            ],
          ),
        Text(
          'Ce qui est enregistré ne sera pas recréé : touchez « Réessayer ».',
          style: AgText.tiny,
        ),
      ],
    ),
  );

  static String _label(WizardStage stage) => switch (stage) {
    WizardStage.site => 'Site',
    WizardStage.lot => 'Lot',
    WizardStage.listing => 'Annonce',
    WizardStage.photos => 'Photos',
  };
}
