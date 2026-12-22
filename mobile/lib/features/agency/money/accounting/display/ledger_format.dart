import 'package:intl/intl.dart';

import '../../../../../core/utils/formatters.dart';
import '../models/ledger_options.dart';

String ledgerDay(DateTime date) =>
    DateFormat('dd MMM yyyy', Formatters.locale).format(date);

String ledgerShortDay(DateTime date) =>
    DateFormat('dd MMM', Formatters.locale).format(date);

String ledgerPeriodLabel(LedgerOptions options) =>
    '${ledgerShortDay(options.from)} – ${ledgerDay(options.to)}'
    '${options.fees ? ' · Frais de recouvrement' : ''}'
    '${options.charges ? ' · Charges' : ''}';

String ledgerCount(int count) =>
    '$count ${count > 1 ? 'écritures' : 'écriture'}';

/// Rôle de chaque journal, dans l'ordre de l'aide du grand livre.
const List<({String key, String help})> ledgerJournalHelp = [
  (key: 'rent', help: 'Appels de loyer et de charges'),
  (key: 'bank', help: 'Paiements reçus'),
  (key: 'fees', help: 'Honoraires de gestion'),
  (key: 'deposits', help: 'Dépôts reçus et restitués'),
  (key: 'recovery', help: 'Frais de recouvrement'),
  (key: 'adjustments', help: 'Extournes et reports'),
  (key: 'purchases', help: 'Dépenses et factures fournisseurs'),
];
