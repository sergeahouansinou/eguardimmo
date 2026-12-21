import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'bank_enums.dart';

class const SuggestionTarget({
  required final String type,
  required final String id,
  required final int amount,
}) {
  factory SuggestionTarget.fromJson(Map<String, Object?> json) =>
      SuggestionTarget(
        type: Json.string(json, 'type'),
        id: Json.string(json, 'id'),
        amount: Json.integer(json, 'amount'),
      );
}

class const BankSuggestion({
  required final String id,
  required final String lineId,
  required final Confidence confidence,
  required final bool preselected,
  required final SuggestionAction action,
  required final List<SuggestionTarget> targets,
  required final List<String> explanationCodes,
}) {
  factory BankSuggestion.fromJson(Map<String, Object?> json) {
    final explanation = Json.childOrNull(json, 'explanation');
    return BankSuggestion(
      id: Json.string(json, 'id'),
      lineId: Json.string(json, 'statement_line_id'),
      confidence: Confidence.parse(Json.string(json, 'confidence')),
      preselected: Json.boolean(json, 'preselected'),
      action: SuggestionAction.parse(Json.string(json, 'action')),
      targets: [
        for (final target in Json.list(json['targets'], 'targets'))
          SuggestionTarget.fromJson(Json.object(target, 'cible')),
      ],
      explanationCodes: explanation == null || explanation['codes'] == null
          ? const []
          : Json.strings(explanation, 'codes'),
    );
  }

  static const _codeLabels = {
    'amount_equals_outstanding': 'Montant égal au reste dû',
    'notice_number_in_remittance': 'Numéro d’avis dans le libellé',
    'invoice_number_in_remittance': 'Numéro de facture dans le libellé',
    'payout_number_in_remittance': 'Numéro de reversement dans le libellé',
    'end_to_end_known': 'Référence de bout en bout connue',
    'tenant_name_in_label': 'Nom du locataire dans le libellé',
    'known_counterparty': 'Tiers déjà rapproché',
    'date_within_window': 'Date proche de l’écriture',
    'amount_equals_entry': 'Montant égal à une écriture',
    'organization_rule': 'Règle de l’agence',
    'ambiguous': 'Plusieurs correspondances possibles',
  };

  List<String> get explanations => [
    for (final code in explanationCodes) _codeLabels[code] ?? code,
  ];
}

class const BookLine({
  required final String lineId,
  required final String entryReference,
  required final DateTime entryDate,
  required final String entryLabel,
  required final Direction side,
  required final Money amount,
  required final bool isReversal,
  required final bool isReversed,
  final String? relation,
}) {
  factory BookLine.fromJson(Map<String, Object?> json) => BookLine(
    lineId: Json.string(json, 'line_id'),
    entryReference: Json.string(json, 'entry_reference'),
    entryDate: Json.day(json, 'entry_date'),
    entryLabel: Json.string(json, 'entry_label'),
    side: Json.string(json, 'side') == 'debit'
        ? Direction.debit
        : Direction.credit,
    amount: Money.fromJson(json, 'amount'),
    isReversal: Json.boolean(json, 'is_reversal'),
    isReversed: Json.boolean(json, 'is_reversed'),
    relation: Json.stringOrNull(json, 'relation'),
  );
}

class const BankLine({
  required final String id,
  required final String accountId,
  required final DateTime bookingDate,
  required final Direction direction,
  required final Money amount,
  required final Money signedAmount,
  required final String label,
  required final LineState state,
  required final int lockVersion,
  required final bool reversal,
  final String? statementId,
  final DateTime? valueDate,
  final String? bankReference,
  final String? counterpartyName,
  final String? counterpartyLast4,
  final String? transactionCode,
  final String? remittanceReference,
  final IgnoreReason? ignoreReason,
  final String? matchId,
  final BankSuggestion? suggestion,
  final List<BookLine> bookLines = const [],
}) {
  factory BankLine.fromJson(Map<String, Object?> json) {
    final suggestion = Json.childOrNull(json, 'suggestion');
    final reason = Json.stringOrNull(json, 'ignore_reason');
    return BankLine(
      id: Json.string(json, 'id'),
      statementId: Json.stringOrNull(json, 'statement_id'),
      accountId: Json.string(json, 'bank_account_id'),
      bookingDate: Json.day(json, 'booking_date'),
      valueDate: json['value_date'] == null
          ? null
          : Json.day(json, 'value_date'),
      direction: Direction.parse(Json.string(json, 'direction')),
      amount: Money.fromJson(json, 'amount'),
      signedAmount: Money.fromJson(json, 'signed_amount'),
      reversal: Json.boolean(json, 'reversal'),
      bankReference: Json.stringOrNull(json, 'bank_reference'),
      transactionCode: Json.stringOrNull(json, 'transaction_code'),
      label: Json.string(json, 'label'),
      remittanceReference: Json.stringOrNull(json, 'remittance_reference'),
      counterpartyName: Json.stringOrNull(json, 'counterparty_name'),
      counterpartyLast4: Json.stringOrNull(json, 'counterparty_last4'),
      state: LineState.parse(Json.string(json, 'state')),
      ignoreReason: reason == null ? null : IgnoreReason.parse(reason),
      lockVersion: Json.integer(json, 'lock_version'),
      matchId: Json.stringOrNull(json, 'match_id'),
      suggestion: suggestion == null
          ? null
          : BankSuggestion.fromJson(suggestion),
      bookLines: json['book_lines'] == null
          ? const []
          : [
              for (final entry in Json.list(json['book_lines'], 'book_lines'))
                BookLine.fromJson(Json.object(entry, 'écriture')),
            ],
    );
  }

  String get title => counterpartyName ?? label;

  bool get isCredit => direction == Direction.credit;
}
