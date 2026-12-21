import 'package:flutter/widgets.dart';

import '../../../../../core/utils/amount_input.dart';
import '../models/detail_commands.dart';
import '../models/quantity.dart';
import '../models/quote_line.dart';
import '../models/tax_rate.dart';

/// Saisie d'une ligne de devis : le texte reste modifiable jusqu'à la
/// validation, qui produit la ligne envoyée (quantité en millièmes, prix HT
/// en unités mineures) ou le message à afficher sous la ligne.
class QuoteLineInput({
  String text = '',
  String quantityText = '1',
  String unitText = '',
  String priceText = '',
  var String? taxKey,
}) {
  final label = TextEditingController(text: text);
  final quantity = TextEditingController(text: quantityText);
  final unit = TextEditingController(text: unitText);
  final price = TextEditingController(text: priceText);
  String? problem;

  factory QuoteLineInput.from(
    QuoteLine line,
    String currency,
    List<TaxRateOption> rates,
  ) {
    String? key;
    for (final rate in rates) {
      if (rate.ratePcm == line.taxRatePcm) {
        key = rate.key;
        break;
      }
    }
    return QuoteLineInput(
      text: line.label,
      quantityText: Quantity.format(line.quantityMilli),
      unitText: line.unit ?? '',
      priceText: AmountInput.editable(line.unitPrice, currency),
      taxKey: key,
    );
  }

  void dispose() {
    label.dispose();
    quantity.dispose();
    unit.dispose();
    price.dispose();
  }

  /// Ligne valide, ou null ; [problem] donne alors la raison.
  QuoteLineDraft? draft(String currency, List<TaxRateOption> rates) {
    problem = null;
    final text = label.text.trim();
    final milli = Quantity.parseMilli(quantity.text);
    final minor = AmountInput.parseMinor(price.text, currency);
    TaxRateOption? rate;
    for (final option in rates) {
      if (option.key == taxKey) rate = option;
    }
    if (text.isEmpty) {
      problem = 'Libellé requis.';
    } else if (milli == null) {
      problem = 'Quantité invalide (3 décimales au plus, supérieure à 0).';
    } else if (minor == null) {
      problem = 'Prix unitaire HT invalide (en $currency).';
    } else if (rate == null) {
      problem = 'Choisissez un taux de TVA.';
    }
    if (problem != null) return null;
    return QuoteLineDraft(
      label: text,
      quantityMilli: milli!,
      unitPrice: minor!,
      taxRateKey: rate!.key,
      taxRatePcm: rate.ratePcm,
      unit: unit.text.trim(),
    );
  }
}
