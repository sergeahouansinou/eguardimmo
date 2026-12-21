import '../../../../core/models/address.dart';
import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'management_report.dart';
import 'report_enums.dart';

class const ReportLine({
  required final int position,
  required final ReportLineKind kind,
  required final DateTime date,
  required final String label,
  required final Money amount,
  required final LineDirection direction,
}) {
  factory ReportLine.fromJson(Map<String, Object?> json) => ReportLine(
    position: Json.integer(json, 'position'),
    kind: ReportLineKind.parse(Json.string(json, 'kind')),
    date: Json.day(json, 'date'),
    label: Json.string(json, 'label'),
    amount: Money.fromJson(json, 'amount'),
    direction: LineDirection.parse(Json.string(json, 'direction')),
  );
}

class const ReportUnit({
  required final String id,
  required final String reference,
  required final String propertyName,
  required final Address address,
  required final List<String> tenants,
  final String? leaseId,
  final String? leaseReference,
}) {
  factory ReportUnit.fromJson(Map<String, Object?> json) => ReportUnit(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    propertyName: Json.string(json, 'property_name'),
    address: Address.fromJson(Json.child(json, 'address')),
    tenants: Json.strings(json, 'tenants'),
    leaseId: Json.stringOrNull(json, 'lease_id'),
    leaseReference: Json.stringOrNull(json, 'lease_reference'),
  );
}

class const ReportMandate({
  required final String id,
  required final String reference,
  required final String status,
}) {
  String get statusLabel => switch (status) {
    'draft' => 'Brouillon',
    'active' => 'Actif',
    'suspended' => 'Suspendu',
    'terminated' => 'Terminé',
    'expired' => 'Expiré',
    _ => status,
  };

  factory ReportMandate.fromJson(Map<String, Object?> json) => ReportMandate(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    status: Json.string(json, 'status'),
  );
}

class const ReportReceipt({
  required final String number,
  required final DateTime issuedOn,
}) {
  factory ReportReceipt.fromJson(Map<String, Object?> json) => ReportReceipt(
    number: Json.string(json, 'number'),
    issuedOn: Json.day(json, 'issued_on'),
  );
}

class const ReportDetail({
  required final ManagementReport report,
  required final List<ReportLine> lines,
  required final List<ReportUnit> units,
  required final List<ReportMandate> mandates,
  required final List<ReportReceipt> receipts,
}) {
  factory ReportDetail.fromJson(Map<String, Object?> json) => ReportDetail(
    report: ManagementReport.fromJson(json),
    lines: _each(json, 'lines', ReportLine.fromJson),
    units: _each(json, 'units', ReportUnit.fromJson),
    mandates: _each(json, 'mandates', ReportMandate.fromJson),
    receipts: _each(json, 'receipts', ReportReceipt.fromJson),
  );

  static List<T> _each<T>(
    Map<String, Object?> json,
    String key,
    T Function(Map<String, Object?>) read,
  ) => [
    for (final entry in Json.list(json[key], key))
      read(Json.object(entry, key)),
  ];

  List<ReportLine> linesOf(ReportLineKind kind) => [
    for (final line in lines)
      if (line.kind == kind) line,
  ];
}
