import 'package:flutter/material.dart';

import '../../spaces/widgets/reg_widgets.dart';
import '../models/tax_statement.dart';
import 'paper_style.dart';
import 'tax_format.dart';

/// « Par bien » : recettes, charges et résultat de chaque bien.
class const TaxPropertyRows({
  super.key,
  required final List<TaxProperty> properties,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RegGroup(
      children: [
        for (final property in properties) _PropertyRow(property: property),
      ],
    );
  }
}

class const _PropertyRow({required final TaxProperty property})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final receipts = property.amountOf('215');
    final charges = property.amountOf('261');
    final result = property.amountOf('263');
    final detail = [
      if (receipts != null) 'Recettes ${TaxFormat.money(receipts)}',
      if (charges != null) 'Charges ${TaxFormat.money(charges)}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PaperText.lineTitle,
                ),
                if (detail.isNotEmpty) Text(detail, style: PaperText.lineSub),
              ],
            ),
          ),
          if (result != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(TaxFormat.money(result), style: PaperText.amount),
                const Text('Résultat', style: PaperText.lineSub),
              ],
            ),
        ],
      ),
    );
  }
}
