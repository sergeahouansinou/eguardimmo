import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import 'supplier_contract.dart';

/// « 01 janv. 2026 » : jour sur deux chiffres, mois abrégé.
String contractDay(DateTime day) =>
    DateFormat('dd MMM yyyy', Formatters.locale).format(day);

String contractPeriod(SupplierContract contract) =>
    '${contractDay(contract.startsOn)} - '
    '${contract.endsOn == null ? 'Indéterminée' : contractDay(contract.endsOn!)}';

String currencySymbolOf(String currency) => NumberFormat.simpleCurrency(
  locale: Formatters.locale,
  name: currency,
).currencySymbol;
