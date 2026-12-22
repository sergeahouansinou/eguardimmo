import '../../../../../core/models/money.dart';
import 'account_ledger.dart';
import 'ledger_kind.dart';
import 'ledger_refs.dart';

/// Une ligne du grand livre avec son tiers et son compte ; le solde est celui
/// du serveur, cumulé par tiers et indépendant des filtres d'affichage.
class const LedgerRow({
  required final LedgerLine line,
  required final PartyRef? party,
  required final AccountRef account,
}) {
  bool get isDebit => !line.debit.isZero;

  Money get amount => isDebit ? line.debit : line.credit;

  LedgerKind get kind => LedgerKind.of(journal: line.journal, debit: isDebit);

  bool get isTenantAccount => account.role == 'tenant_receivable';

  String get whoLabel =>
      party != null ? (isTenantAccount ? 'Locataire' : 'Tiers') : 'Compte';

  String get who =>
      party?.displayName ??
      (kind == LedgerKind.charge ? 'Charges générales' : 'Sans tiers');

  static List<LedgerRow> allOf(AccountLedger ledger) => [
    for (final group in ledger.groups)
      for (final line in group.lines)
        LedgerRow(line: line, party: group.party, account: ledger.account),
  ];
}
