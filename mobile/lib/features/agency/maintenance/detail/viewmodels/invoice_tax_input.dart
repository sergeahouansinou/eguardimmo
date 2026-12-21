import 'package:flutter/widgets.dart';

import '../../../../../core/utils/amount_input.dart';
import '../models/detail_commands.dart';
import '../models/tax_rate.dart';

/// Ligne de ventilation d'une facture : base HT et TVA pour un taux, saisies
/// telles qu'elles figurent sur le document du prestataire.
class InvoiceTaxInput({var String? taxKey}) {
  final base = TextEditingController();
  final tax = TextEditingController();
  String? problem;

  void dispose() {
    base.dispose();
    tax.dispose();
  }

  TaxRateOption? rateIn(List<TaxRateOption> rates) {
    for (final rate in rates) {
      if (rate.key == taxKey) return rate;
    }
    return null;
  }

  /// TVA théorique de la base saisie : aide à la saisie, jamais envoyée seule.
  void fillTax(String currency, List<TaxRateOption> rates) {
    final rate = rateIn(rates);
    final minor = AmountInput.parseMinor(base.text, currency);
    if (rate == null || minor == null) return;
    final computed = (minor * rate.ratePcm + 50000) ~/ 100000;
    tax.text = AmountInput.editable(computed, currency);
  }

  InvoiceTaxDraft? draft(String currency, List<TaxRateOption> rates) {
    problem = null;
    final rate = rateIn(rates);
    final baseMinor = AmountInput.parseMinor(base.text, currency);
    final taxMinor = AmountInput.parseMinor(tax.text, currency);
    if (rate == null) {
      problem = 'Choisissez un taux de TVA.';
    } else if (baseMinor == null || baseMinor < 1) {
      problem = 'Base HT invalide (en $currency).';
    } else if (taxMinor == null) {
      problem = 'TVA invalide (en $currency).';
    }
    if (problem != null) return null;
    return InvoiceTaxDraft(
      taxRateKey: rate!.key,
      base: baseMinor!,
      tax: taxMinor!,
    );
  }
}
