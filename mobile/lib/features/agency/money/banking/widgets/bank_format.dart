import 'package:intl/intl.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/utils/formatters.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';

/// Montant signé des planches : « +1 060,00 € », « −5 000,00 € ».
String movementAmount(Money amount, Direction direction) {
  final text = Money(amount.minor.abs(), amount.currency).text;
  return '${direction == Direction.credit ? '+' : '−'}$text';
}

String ledgerShortName(LedgerRole role) => switch (role) {
  LedgerRole.trustBank => 'Mandants',
  LedgerRole.bank => 'Agence',
};

String ledgerRoleBadge(LedgerRole role) => switch (role) {
  LedgerRole.trustBank => 'Cantonnement',
  LedgerRole.bank => 'Agence',
};

String monthName(DateTime day) {
  final text = DateFormat.MMMM(Formatters.locale).format(day);
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

String maskedAccount(String last4) => '•••• $last4';

/// Texte cherché pour un mouvement : libellé, tiers et montant (virgule).
bool movementMatches(BankLine line, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return true;
  final units = (line.amount.minor.abs() / 100).toString().replaceAll('.', ',');
  final haystack = '${line.title} ${line.label} $units'.toLowerCase();
  return haystack.contains(needle);
}
