import '../../../../core/utils/json_reader.dart';
import 'inspection.dart';
import 'inspection_element.dart';

class const InspectionTenant({
  required final String id,
  required final String name,
}) {}

/// Ligne de la liste transversale `GET /org/{org}/reporting/inspections` :
/// l'état des lieux avec le bail, les locataires et le lot.
class const InspectionRow({
  required final String id,
  required final String reference,
  required final InspectionStatus status,
  required final InspectionKind kind,
  required final DateTime performedOn,
  required final InspectionPerformer performer,
  required final String? recordedBy,
  required final int signatoryCount,
  required final int elementsCount,
  required final bool? exitMatchesEntry,
  required final DateTime? publishedOn,
  required final String leaseId,
  required final String leaseReference,
  required final List<InspectionTenant> tenants,
  required final String? unitReference,
  required final String? propertyName,
  required final String? addressLine,
}) {
  factory InspectionRow.fromJson(Map<String, Object?> json) {
    final lease = Json.child(json, 'lease');
    final unit = Json.childOrNull(json, 'unit');
    final recorder = Json.childOrNull(json, 'recorded_by');
    final address = unit == null ? null : Json.childOrNull(unit, 'address');
    final conformity = json['exit_matches_entry'];
    if (conformity != null && conformity is! bool) {
      throw const FormatException('« exit_matches_entry » : booléen attendu');
    }
    return InspectionRow(
      id: Json.string(json, 'id'),
      reference: Json.string(json, 'reference'),
      status: InspectionStatus.parse(Json.string(json, 'status')),
      kind: InspectionKind.parse(Json.string(json, 'kind')),
      performedOn: Json.day(json, 'performed_on'),
      performer: InspectionPerformer.parse(Json.string(json, 'performed_by')),
      recordedBy: recorder == null ? null : Json.string(recorder, 'name'),
      signatoryCount: Json.integer(json, 'signatories'),
      elementsCount: Json.integer(json, 'elements_count'),
      exitMatchesEntry: conformity as bool?,
      publishedOn: json['published_on'] == null
          ? null
          : Json.day(json, 'published_on'),
      leaseId: Json.string(lease, 'id'),
      leaseReference: Json.string(lease, 'reference'),
      tenants: [
        for (final entry in Json.list(json['tenants'], 'tenants'))
          InspectionTenant(
            id: Json.string(Json.object(entry, 'locataire'), 'id'),
            name: Json.string(Json.object(entry, 'locataire'), 'display_name'),
          ),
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

  String get title => propertyName ?? unitReference ?? 'Lot non précisé';

  List<String> get tenantNames => [for (final tenant in tenants) tenant.name];

  String get tenantsLabel =>
      tenants.isEmpty ? 'Aucun locataire' : tenantNames.join(', ');

  String get countLabel => elementsCountLabel(elementsCount);

  bool get isSigned => signatoryCount > 0;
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
