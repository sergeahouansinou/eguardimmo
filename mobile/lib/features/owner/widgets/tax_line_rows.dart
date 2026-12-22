import 'package:flutter/material.dart';

import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tax_statement.dart';
import 'paper_style.dart';
import 'tax_format.dart';

/// « Détail des lignes » : code du formulaire, libellé et montant arrondi.
class const TaxLineRows({super.key, required final List<TaxLine> lines})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RegGroup(children: [for (final line in lines) _LineRow(line: line)]);
  }
}

class const _LineRow({required final TaxLine line}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = TaxFormat.lineLabel(line.code, line.label);
    final amount = TaxFormat.money(line.rounded);
    return Semantics(
      container: true,
      label: 'Ligne ${line.code}, $label, $amount',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 34,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: HomeColors.accentTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    line.code,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 20 / 11,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.accentDark,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  label,
                  style: SpText.support.copyWith(color: HomeColors.text),
                ),
              ),
              Text(
                amount,
                maxLines: 1,
                style: line.isTotal
                    ? PaperText.amount.copyWith(fontWeight: FontWeight.w800)
                    : PaperText.amount,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
