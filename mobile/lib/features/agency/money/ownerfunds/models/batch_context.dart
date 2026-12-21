import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'payouts_overview.dart';

class const BatchLine({
  required final String itemId,
  required final MandantRef mandant,
  required final int unitCount,
  required final String? label,
}) {
  factory BatchLine.fromJson(Map<String, Object?> json) => BatchLine(
    itemId: Json.string(json, 'id'),
    mandant: MandantRef.fromJson(Json.child(json, 'mandant')),
    unitCount: Json.integer(json, 'unit_count'),
    label: Json.stringOrNull(json, 'label'),
  );
}

class const BatchControls({
  required final int bankOk,
  required final int bankTotal,
  required final int mandatesInForce,
  required final int mandatesTotal,
  required final bool fundsCovered,
}) {}

/// Éclairage d'un lot : noms des mandants, date prévue, totaux et contrôles
/// calculés par le serveur (`/reporting/funds/payouts/batches/{id}`).
class const BatchContext({
  required final Map<String, BatchLine> lines,
  required final DateTime? scheduledOn,
  required final Money totalNet,
  required final Money? totalFees,
  required final Money trustBank,
  required final Money required,
  required final Money surplus,
  required final BatchControls controls,
}) {
  factory BatchContext.fromJson(Map<String, Object?> json) {
    final totals = Json.child(json, 'totals');
    final funds = Json.child(json, 'funds');
    final controls = Json.child(json, 'controls');
    final bank = Json.child(controls, 'bank_accounts');
    final mandates = Json.child(controls, 'mandates');
    return BatchContext(
      lines: {
        for (final entry in Json.list(json['items'], 'items'))
          Json.string(Json.object(entry, 'ligne'), 'id'): BatchLine.fromJson(
            Json.object(entry, 'ligne'),
          ),
      },
      scheduledOn: json['scheduled_on'] == null
          ? null
          : Json.day(json, 'scheduled_on'),
      totalNet: Money.fromJson(totals, 'net'),
      totalFees: Money.fromJsonOrNull(totals, 'fees_settled'),
      trustBank: Money.fromJson(funds, 'trust_bank'),
      required: Money.fromJson(funds, 'required'),
      surplus: Money.fromJson(funds, 'surplus'),
      controls: BatchControls(
        bankOk: Json.integer(bank, 'ok'),
        bankTotal: Json.integer(bank, 'total'),
        mandatesInForce: Json.integer(mandates, 'in_force'),
        mandatesTotal: Json.integer(mandates, 'total'),
        fundsCovered: Json.boolean(Json.child(controls, 'funds'), 'covered'),
      ),
    );
  }
}
