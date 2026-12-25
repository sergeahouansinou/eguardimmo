import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../models/listing.dart';
import '../../models/listing_enums.dart';
import '../home/home_style.dart';
import 'detail_style.dart';

/// Barre d'action flottante en verre : prix à gauche, visite et réservation
/// à droite. Le contenu défile dessous.
class const DetailDock({
  super.key,
  required final ListingSummary listing,
  required final VoidCallback onVisit,
  required final VoidCallback onReserve,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shortStay = listing.kind == ListingKind.shortStay;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: DetailColors.dockLine),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                EgBrightness.pick(
                  const Color(0xB8FFFFFF),
                  const Color(0xB81F1F1F),
                ),
                EgBrightness.pick(
                  const Color(0x80FFFFFF),
                  const Color(0x801F1F1F),
                ),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 5, 5, 5),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          Formatters.moneyCompact(
                            listing.price.minor,
                            currency: listing.price.currency,
                          ),
                          style: TextStyle(
                            fontSize: 18,
                            height: 22 / 18,
                            fontWeight: FontWeight.w600,
                            color: HomeColors.text,
                          ),
                        ),
                      ),
                      Text(
                        listing.priceUnit.label,
                        style: TextStyle(
                          fontSize: 11,
                          height: 14 / 11,
                          color: HomeColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (shortStay) ...[
                  Flexible(
                    child: AppButton(
                      label: 'Visite',
                      style: AppButtonStyle.ghost,
                      onPressed: onVisit,
                    ),
                  ),
                  Flexible(
                    child: AppButton(label: 'Réserver', onPressed: onReserve),
                  ),
                ] else
                  Flexible(
                    child: AppButton(
                      label: 'Demander une visite',
                      onPressed: onVisit,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
