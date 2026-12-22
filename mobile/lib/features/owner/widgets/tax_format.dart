import 'package:intl/intl.dart';

import '../../../core/models/money.dart';
import '../../../core/utils/formatters.dart';

const _shortLabels = {
  '211': 'Loyers bruts encaissés',
  '221': 'Frais d’administration et de gestion',
  '224': 'Réparations, entretien et amélioration',
  '227': 'Taxes foncières',
  '250': 'Intérêts d’emprunt',
  '261': 'Total frais, charges et intérêts',
};

/// Montants du récapitulatif : arrondis à l'euro par le serveur, signe moins
/// typographique.
abstract final class TaxFormat() {
  static String money(Money amount) {
    final text = Formatters.moneyCompact(
      amount.minor,
      currency: amount.currency,
    );
    return text.startsWith('-') ? '−${text.substring(1)}' : text;
  }

  static String lineLabel(String code, String serverLabel) =>
      _shortLabels[code] ?? serverLabel;

  static String percent(int basisPoints) => basisPoints % 100 == 0
      ? '${basisPoints ~/ 100}'
      : NumberFormat('0.##', Formatters.locale).format(basisPoints / 100);
}
