import '../../../../../core/models/money.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import 'owner_funds_enums.dart';

class const FeeStatement({
  required final String id,
  required final String mandateId,
  required final String mandantId,
  required final String month,
  required final Money baseRent,
  required final Money baseCharges,
  required final FeeKind kind,
  required final int? rateBp,
  required final bool minimumApplied,
  required final Money net,
  required final Money tax,
  required final Money total,
  required final Money carriedNet,
  required final String? invoiceId,
  required final String? creditNoteId,
}) {
  factory FeeStatement.fromJson(Map<String, Object?> json) => FeeStatement(
    id: Json.string(json, 'id'),
    mandateId: Json.string(json, 'mandate_id'),
    mandantId: Json.string(json, 'mandant_party_id'),
    month: Json.string(json, 'month'),
    baseRent: Money.fromJson(json, 'base_rent'),
    baseCharges: Money.fromJson(json, 'base_charges'),
    kind: FeeKind.parse(Json.string(json, 'fee_kind')),
    rateBp: Json.integerOrNull(json, 'rate_bp'),
    minimumApplied: Json.boolean(json, 'minimum_applied'),
    net: Money.fromJson(json, 'fee_net'),
    tax: Money.fromJson(json, 'tax_amount'),
    total: Money.fromJson(json, 'fee_total'),
    carriedNet: Money.fromJson(json, 'carried_net'),
    invoiceId: Json.stringOrNull(json, 'invoice_id'),
    creditNoteId: Json.stringOrNull(json, 'credit_note_id'),
  );

  static CursorPage<FeeStatement> page(Object? body) =>
      CursorPages.parse(body, 'honoraires', FeeStatement.fromJson);

  String? get rateText => rateBp == null ? null : percentText(rateBp!);

  /// Points de base en pourcentage (« 8 », « 7,5 »), sans flottant.
  static String percentText(int basisPoints) {
    final whole = basisPoints ~/ 100;
    final fraction = (basisPoints % 100).toString().padLeft(2, '0');
    final trimmed = fraction.replaceFirst(RegExp(r'0+$'), '');
    return '${trimmed.isEmpty ? '$whole' : '$whole,$trimmed'} %';
  }
}
