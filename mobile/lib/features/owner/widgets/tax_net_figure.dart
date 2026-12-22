import 'package:flutter/material.dart';

import '../../../core/models/money.dart';
import '../../spaces/widgets/space_style.dart';
import 'tax_format.dart';

/// Revenu foncier net : libellé, grand chiffre vert (rouge en déficit) et
/// référence de la ligne 263.
class const TaxNetFigure({
  super.key,
  required final int year,
  required final Money net,
  required final String reference,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            'Revenu foncier net · revenus $year',
            style: SpText.support.copyWith(fontWeight: FontWeight.w500),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              TaxFormat.money(net),
              maxLines: 1,
              style: TextStyle(
                fontSize: 24,
                height: 32 / 24,
                fontWeight: FontWeight.w600,
                color: net.minor >= 0 ? SpColors.okDark : HomeColors.error,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(reference, style: SpText.support),
        ],
      ),
    );
  }
}
