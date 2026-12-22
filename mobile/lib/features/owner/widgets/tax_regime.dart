import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';
import '../models/tax_statement.dart';
import 'paper_note.dart';
import 'tax_format.dart';

/// Régime d'imposition : micro-foncier et réel côte à côte, le plus favorable
/// teinté, puis la note sur le choix du régime.
class const TaxRegime({super.key, required final TaxMicro micro})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Expanded(
                  child: _Option(
                    label: 'Micro-foncier',
                    value: TaxFormat.money(micro.baseAfterAllowance),
                    caption:
                        'Après abattement de ${TaxFormat.percent(micro.allowanceBp)} %',
                    best: micro.microIsBetter,
                  ),
                ),
                Expanded(
                  child: _Option(
                    label: 'Régime réel',
                    value: TaxFormat.money(micro.realBase),
                    caption: 'Charges déduites',
                    best: micro.realIsBetter,
                  ),
                ),
              ],
            ),
          ),
          PaperNote(
            text:
                'Le micro-foncier est possible jusqu’à ${TaxFormat.money(micro.threshold)} de recettes. Vous choisissez votre régime : l’agence ne le fait pas pour vous.',
          ),
        ],
      ),
    );
  }
}

class const _Option({
  required final String label,
  required final String value,
  required final String caption,
  required final bool best,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      selected: best,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: best ? HomeColors.chipSelected : HomeColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: best ? HomeColors.accent : HomeColors.control,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(label, style: SpText.tiny),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, maxLines: 1, style: SpText.strong),
              ),
              Text(caption, style: SpText.tiny),
              if (best)
                Text(
                  'Plus favorable',
                  style: SpText.support.copyWith(
                    fontWeight: FontWeight.w600,
                    color: SpColors.okDark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
