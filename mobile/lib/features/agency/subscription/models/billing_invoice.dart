import '../../../../core/utils/json_reader.dart';
import '../../../../core/widgets/status_pill.dart';
import 'billing_catalog.dart';

class const BillingInvoice({
  required final String id,
  required final String? number,
  required final DateTime issuedAt,
  required final Money total,
  required final String status,
  required final Uri? pdfUrl,
  required final Uri? hostedUrl,
}) {
  factory BillingInvoice.fromJson(Map<String, Object?> json) => BillingInvoice(
    id: Json.string(json, 'id'),
    number: Json.stringOrNull(json, 'number'),
    issuedAt: Json.date(json, 'issued_at'),
    total: Money.fromJson(Json.child(json, 'total')),
    status: Json.string(json, 'status'),
    pdfUrl: _https(Json.stringOrNull(json, 'pdf_url')),
    hostedUrl: _https(Json.stringOrNull(json, 'hosted_url')),
  );

  static Uri? _https(String? value) {
    if (value == null) return null;
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }

  Uri? get link => pdfUrl ?? hostedUrl;

  String get title => number ?? 'Facture sans numéro';

  String get statusLabel => switch (status) {
    'paid' => 'Payée',
    'open' => 'À payer',
    'draft' => 'Brouillon',
    'void' => 'Annulée',
    'uncollectible' => 'Irrécouvrable',
    _ => status,
  };

  PillTone get statusTone => switch (status) {
    'paid' => PillTone.success,
    'open' => PillTone.warning,
    'uncollectible' => PillTone.danger,
    _ => PillTone.neutral,
  };
}
