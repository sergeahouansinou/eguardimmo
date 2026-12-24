import '../../../../../core/utils/json_reader.dart';
import '../../../models/portfolio.dart';

/// Le bail dont on reprend le solde : ce que la fiche « Bail concerné » montre.
class const OpeningLease({
  required final String id,
  required final String title,
  required final String tenants,
  required final AgencyLeasePhase phase,
  required final DateTime startsOn,
  required final String currency,
  final String? regime,
  final DateTime? endsOn,
}) {
  factory OpeningLease.fromJson(Map<String, Object?> json, {String? city}) {
    final unit = Json.childOrNull(json, 'main_unit');
    final property = unit == null ? null : Json.child(unit, 'property');
    final propertyName = property == null
        ? null
        : Json.string(property, 'name');
    final place = city?.trim().isNotEmpty ?? false
        ? city!.trim()
        : unit == null
        ? null
        : Json.string(unit, 'reference');
    final names = [
      for (final entry in Json.list(json['tenants'], 'locataires'))
        Json.string(Json.object(entry, 'locataire'), 'display_name'),
    ];
    return OpeningLease(
      id: Json.string(json, 'id'),
      title: [?propertyName, ?place].join(' · '),
      tenants: names.join(', '),
      phase: AgencyLeasePhase.parse(Json.string(json, 'phase')),
      startsOn: Json.day(json, 'starts_on'),
      endsOn: json['end_date'] == null ? null : Json.day(json, 'end_date'),
      currency: Json.string(json, 'currency'),
      regime: _regime(Json.stringOrNull(json, 'regime_key')),
    );
  }

  static String? _regime(String? key) {
    if (key == null) return null;
    if (key.contains('unfurnished')) return 'Bail nu';
    if (key.contains('furnished')) return 'Bail meublé';
    return null;
  }

  String get subtitle =>
      [tenants, ?regime].where((part) => part.isNotEmpty).join(' · ');
}
