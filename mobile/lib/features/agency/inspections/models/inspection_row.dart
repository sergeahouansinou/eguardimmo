import '../../../../core/utils/json_reader.dart';
import 'inspection.dart';

/// Ligne de la liste transversale `GET /org/{org}/reporting/inspections` :
/// l'état des lieux avec le bail, les locataires et le lot.
class const InspectionRow({
  required final String id,
  required final InspectionKind kind,
  required final DateTime performedOn,
  required final InspectionPerformer performer,
  required final String? recordedBy,
  required final int signatoryCount,
  required final DateTime? publishedOn,
  required final String leaseId,
  required final String leaseReference,
  required final List<String> tenantNames,
  required final String? unitReference,
  required final String? propertyName,
  required final String? addressLine,
}) {
  factory InspectionRow.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final unit = Json.childOrNull(json, 'unit');
    final recorder = Json.childOrNull(json, 'recorded_by');
    final address = unit == null ? null : Json.childOrNull(unit, 'address');
    return InspectionRow(
      id: Json.string(json, 'id'),
      kind: InspectionKind.parse(Json.string(json, 'kind')),
      performedOn: Json.day(json, 'performed_on'),
      performer: InspectionPerformer.parse(Json.string(json, 'performed_by')),
      recordedBy: recorder == null ? null : Json.string(recorder, 'name'),
      signatoryCount: Json.integer(json, 'signatories'),
      publishedOn: json['published_on'] == null
          ? null
          : Json.day(json, 'published_on'),
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.string(lease, 'reference'),
      tenantNames: [
        for (final tenant in Json.list(json['tenants'], 'tenants'))
          Json.string(Json.object(tenant, 'locataire'), 'display_name'),
      ],
      unitReference: unit == null ? null : Json.string(unit, 'reference'),
      propertyName: unit == null
          ? null
          : Json.string(Json.child(unit, 'property'), 'name'),
      addressLine: address == null
          ? null
          : [
              Json.string(address, 'line1'),
              '${Json.string(address, 'postal_code')} ${Json.string(address, 'city')}',
            ].join(', '),
    );
  }

  bool get isPublished => publishedOn != null;

  bool get isSigned => signatoryCount > 0;

  String get unitLabel => switch ((propertyName, unitReference)) {
    (final property?, final unit?) => '$property · $unit',
    (final property?, null) => property,
    (null, final unit?) => unit,
    _ => 'Lot non précisé',
  };

  String get tenantsLabel =>
      tenantNames.isEmpty ? 'Aucun locataire' : tenantNames.join(', ');
}

typedef InspectionRowsPage = ({List<InspectionRow> rows, int lastPage});

InspectionRowsPage parseInspectionRowsPage(Object? body) {
  final root = Json.object(body, 'états des lieux');
  return (
    rows: [
      for (final entry in Json.dataList(root, 'états des lieux'))
        InspectionRow.fromJson(Json.object(entry, 'état des lieux')),
    ],
    lastPage: Json.integer(Json.child(root, 'meta'), 'last_page'),
  );
}
