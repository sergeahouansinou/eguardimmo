import '../../../../../core/utils/formatters.dart';
import 'owner_funds_enums.dart';

class const HoldCommand({
  required final String mandantId,
  required final HoldKind kind,
  required final int? amountMinor,
  required final HoldReason reason,
  required final String comment,
}) {
  Map<String, Object?> toBody() => {
    'mandant_party_id': mandantId,
    'kind': kind.key,
    if (kind == HoldKind.reserve) 'amount': ?amountMinor,
    'reason': reason.key,
    if (comment.isNotEmpty) 'comment': comment,
  };

  String get fingerprint =>
      'hold|$mandantId|${kind.key}|$amountMinor|${reason.key}|$comment';
}

class const ExecuteCommand({
  required final DateTime executedOn,
  required final String reference,
  required final bool acknowledgeAccountChange,
}) {
  Map<String, Object?> toBody() => {
    'executed_on': Formatters.isoDate(executedOn),
    if (reference.isNotEmpty) 'reference': reference,
    if (acknowledgeAccountChange) 'acknowledge_account_change': true,
  };

  String get fingerprint =>
      '${Formatters.isoDate(executedOn)}|$reference|$acknowledgeAccountChange';
}

/// Apport sur fonds propres ou prélèvement d'honoraires : même corps.
class const TrustMovementCommand({
  required final int amountMinor,
  required final DateTime executedOn,
  required final String reference,
}) {
  Map<String, Object?> toBody() => {
    'amount': amountMinor,
    'executed_on': Formatters.isoDate(executedOn),
    if (reference.isNotEmpty) 'reference': reference,
  };

  String get fingerprint =>
      '$amountMinor|${Formatters.isoDate(executedOn)}|$reference';
}

class const ApproveCommand({
  required final String iban,
  required final String holderName,
}) {
  String get fingerprint => '$iban|$holderName';
}

class const FeeSimulationCommand({
  required final String mandateId,
  required final FeeKind kind,
  required final int? basisPoints,
  required final int? flatMinor,
  required final FeeBase base,
  required final int minimumMinor,
  required final FeeTaxMode taxMode,
  required final int months,
}) {
  Map<String, Object?> toBody() => {
    'mandate_id': mandateId,
    'fee_kind': kind.key,
    if (kind == FeeKind.percentage) 'fee_basis_points': ?basisPoints,
    if (kind == FeeKind.flat) 'fee_flat_amount': ?flatMinor,
    'fee_base': base.key,
    'fee_minimum_amount': minimumMinor,
    'fee_tax_mode': taxMode.key,
    'months': months,
  };
}
