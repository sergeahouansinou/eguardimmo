import 'package:flutter/material.dart';

import '../../../core/models/money.dart';
import '../../spaces/widgets/space_style.dart';
import 'owner_icons.dart';
import 'owner_text.dart';

/// Loyers encaissés du mois : chiffre sans cadre et montant appelé.
class const HomeBigFigure({
  super.key,
  required final Money collected,
  required final Money called,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          const Text(
            'Loyers encaissés',
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w500,
              color: HomeColors.muted,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              collected.text,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 24,
                height: 32 / 24,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text('sur ${called.text} appelés', style: SpText.support),
        ],
      ),
    );
  }
}

/// Taux d'encaissement du mois : valeur au dixième et barre de 6 px.
class const HomeCollectionRate({
  super.key,
  required final Money collected,
  required final Money called,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ratio = (collected.minor / called.minor).clamp(0.0, 1.0);
    final tenths = (collected.minor * 1000 / called.minor).round().clamp(
      0,
      1000,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        spacing: 8,
        children: [
          Row(
            spacing: 6,
            children: [
              const ExcludeSemantics(
                child: Icon(
                  OwnerIcons.rate,
                  size: 16,
                  color: HomeColors.accent,
                ),
              ),
              const Expanded(
                child: Text(
                  'Taux d’encaissement',
                  style: TextStyle(
                    fontSize: 11,
                    height: 20 / 11,
                    color: HomeColors.muted,
                  ),
                ),
              ),
              Text(
                tenthsPercentText(tenths),
                style: const TextStyle(
                  fontSize: 18,
                  height: 20 / 18,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.text,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Semantics(
            label: 'Taux d’encaissement ${tenthsPercentText(tenths)}',
            excludeSemantics: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ColoredBox(color: HomeColors.accentTint),
                    ),
                    Positioned.fill(
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: ratio,
                        child: const ColoredBox(color: HomeColors.accent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
