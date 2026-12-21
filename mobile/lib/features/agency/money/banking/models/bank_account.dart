import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'bank_enums.dart';
import 'csv_profile.dart';

class const BankAccount({
  required final String id,
  required final LedgerRole ledgerRole,
  required final String label,
  required final String holderName,
  required final IdentifierKind identifierKind,
  required final String last4,
  required final String currency,
  required final bool closed,
  required final DateTime reconciliationFrom,
  required final Money openingBalance,
  final String? bankName,
  final String? country,
  final String? replacesId,
  final CsvProfile? csvProfile,
  final DateTime? lastReconciledOn,
  final DateTime? closedAt,
}) {
  factory BankAccount.fromJson(Map<String, Object?> json) {
    final profile = Json.childOrNull(json, 'csv_profile');
    return BankAccount(
      id: Json.string(json, 'id'),
      ledgerRole: LedgerRole.parse(Json.string(json, 'ledger_role')),
      label: Json.string(json, 'label'),
      bankName: Json.stringOrNull(json, 'bank_name'),
      holderName: Json.string(json, 'holder_name'),
      identifierKind: IdentifierKind.parse(
        Json.string(json, 'identifier_kind'),
      ),
      last4: Json.string(json, 'last4'),
      country: Json.stringOrNull(json, 'country'),
      currency: Json.string(json, 'currency'),
      closed: Json.string(json, 'status') == 'closed',
      reconciliationFrom: Json.day(json, 'reconciliation_from'),
      openingBalance: Money.fromJson(json, 'opening_bank_balance'),
      replacesId: Json.stringOrNull(json, 'replaces_id'),
      csvProfile: profile == null ? null : CsvProfile.fromJson(profile),
      lastReconciledOn: json['last_reconciled_on'] == null
          ? null
          : Json.day(json, 'last_reconciled_on'),
      closedAt: Json.dateOrNull(json, 'closed_at'),
    );
  }

  String get maskedIdentifier => '•••• $last4';

  String get title => bankName == null ? label : '$label · $bankName';
}

/// Valeurs saisies pour créer, modifier ou remplacer un compte. Le solde est
/// en unités mineures signées ; le serveur valide l'IBAN et la devise.
class const BankAccountDraft({
  required final String label,
  required final String holderName,
  required final IdentifierKind identifierKind,
  required final String identifier,
  required final DateTime reconciliationFrom,
  required final int openingBalance,
  final LedgerRole? ledgerRole,
  final String? bankName,
  final String? country,
  final CsvProfile? csvProfile,
}) {}
