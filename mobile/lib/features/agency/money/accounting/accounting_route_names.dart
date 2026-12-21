import '../../../../core/routes/route_args.dart';
import '../money_route_names.dart';

abstract final class AccountingRoutes() {
  static const entry = '${MoneyRoutes.entries}/detail';
  static const leaseStatement = '${MoneyRoutes.ledger}/bail';
  static const lines = '${MoneyRoutes.entries}/lignes';
}

/// Grand livre ouvert sur un compte (depuis la balance ou une écriture).
class const LedgerArgs({final String? account, final String? currency}) {
  bool get isValid =>
      (account == null || ResourceArgs(account!).isValid) &&
      (currency == null || RegExp(r'^[A-Z]{3}$').hasMatch(currency!));

  @override
  bool operator ==(Object other) =>
      other is LedgerArgs &&
      other.account == account &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(account, currency);
}

/// Lignes de journal ouvertes sur un compte et une devise (tous deux facultatifs).
class const LinesArgs({final String? account, final String? currency}) {
  bool get isValid =>
      (account == null || ResourceArgs(account!).isValid) &&
      (currency == null || RegExp(r'^[A-Z]{3}$').hasMatch(currency!));

  @override
  bool operator ==(Object other) =>
      other is LinesArgs &&
      other.account == account &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(account, currency);
}

class const LeaseStatementArgs({
  required final String lease,
  required final String currency,
  final String? label,
}) {
  bool get isValid =>
      ResourceArgs(lease).isValid && RegExp(r'^[A-Z]{3}$').hasMatch(currency);

  @override
  bool operator ==(Object other) =>
      other is LeaseStatementArgs &&
      other.lease == lease &&
      other.currency == currency &&
      other.label == label;

  @override
  int get hashCode => Object.hash(lease, currency, label);
}
