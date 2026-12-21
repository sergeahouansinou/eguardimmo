import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

class const RentReceipt({
  required final String id,
  required final String number,
  required final String leaseId,
  required final String? leaseReference,
  required final String installmentId,
  required final List<String> tenants,
  required final String? unitLabel,
  required final DateTime? periodStart,
  required final DateTime? periodEnd,
  required final Money rent,
  required final Money charges,
  required final Money vat,
  required final Money total,
  required final DateTime issuedOn,
  required final bool isVoid,
  required final DateTime? voidedAt,
  required final String? voidReason,
}) {
  factory RentReceipt.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final unit = Json.childOrNull(json, 'unit');
    final period = Json.childOrNull(json, 'period');
    final amounts = Json.child(json, 'amounts');
    return RentReceipt(
      id: Json.string(json, 'id'),
      number: Json.string(json, 'number'),
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.stringOrNull(lease, 'reference'),
      installmentId: Json.string(json, 'installment_id'),
      tenants: Json.strings(json, 'tenants'),
      unitLabel: unit == null
          ? null
          : '${Json.string(unit, 'property_name')} · ${Json.string(unit, 'reference')}',
      periodStart: period == null ? null : Json.day(period, 'start'),
      periodEnd: period == null ? null : Json.day(period, 'end'),
      rent: Money.fromJson(amounts, 'rent'),
      charges: Money.fromJson(amounts, 'charges'),
      vat: Money.fromJson(amounts, 'vat'),
      total: Money.fromJson(amounts, 'total'),
      issuedOn: Json.day(json, 'issued_on'),
      isVoid: Json.boolean(json, 'is_void'),
      voidedAt: Json.dateOrNull(json, 'voided_at'),
      voidReason: Json.stringOrNull(json, 'void_reason'),
    );
  }

  String get tenantLabel =>
      tenants.isEmpty ? 'Locataire non renseigné' : tenants.join(', ');
}
