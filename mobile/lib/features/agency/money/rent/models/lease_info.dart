import '../../../../../core/utils/json_reader.dart';

class const LeaseInfo({
  required final String id,
  required final String reference,
  required final String currency,
  required final String phase,
  required final String periodicity,
  required final DateTime startsOn,
  required final List<String> tenantNames,
  final String? unitLabel,
}) {
  factory LeaseInfo.fromJson(Map<String, Object?> json) {
    final unit = Json.childOrNull(json, 'main_unit');
    return LeaseInfo(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      currency: Json.string(json, 'currency'),
      phase: Json.string(json, 'phase'),
      periodicity: Json.string(json, 'periodicity'),
      startsOn: Json.day(json, 'starts_on'),
      unitLabel: unit == null
          ? null
          : '${Json.string(Json.child(unit, 'property'), 'name')} · ${Json.string(unit, 'reference')}',
      tenantNames: [
        for (final tenant in Json.list(json['tenants'], 'tenants'))
          Json.string(Json.object(tenant, 'locataire'), 'display_name'),
      ],
    );
  }

  String get tenantLabel =>
      tenantNames.isEmpty ? 'Locataire non renseigné' : tenantNames.join(', ');

  bool get isEnded => phase == 'ended';

  String get periodicityLabel => switch (periodicity) {
    'monthly' => 'Mensuelle',
    'quarterly' => 'Trimestrielle',
    'semiannual' => 'Semestrielle',
    'annual' => 'Annuelle',
    _ => periodicity,
  };

  String get title => '$tenantLabel · $reference';
}

class const LeaseDirectory(final Map<String, LeaseInfo> byId) {
  static const empty = LeaseDirectory({});

  LeaseInfo? of(String leaseId) => byId[leaseId];

  String tenantOf(String leaseId, {String fallback = 'Locataire'}) =>
      byId[leaseId]?.tenantLabel ?? fallback;

  String? unitOf(String leaseId) => byId[leaseId]?.unitLabel;
}
