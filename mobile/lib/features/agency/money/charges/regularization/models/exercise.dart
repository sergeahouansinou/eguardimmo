import '../../../../../../core/models/money.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../common/models/charges_enums.dart';
import 'statement_summary.dart';

class const ItemSource({
  required final SourceKind kind,
  required final String id,
  required final Money amount,
}) {
  factory ItemSource.fromJson(Map<String, Object?> json) => ItemSource(
    kind: SourceKind.parse(Json.string(json, 'kind')),
    id: Json.string(json, 'id'),
    amount: Money.fromJson(json, 'amount'),
  );
}

class const ItemConsumption({
  required final String unitId,
  required final int quantityMilli,
}) {
  factory ItemConsumption.fromJson(Map<String, Object?> json) =>
      ItemConsumption(
        unitId: Json.string(json, 'unit_id'),
        quantityMilli: Json.integer(json, 'quantity_milli'),
      );
}

class const ExerciseItem({
  required final String id,
  required final String label,
  required final String rubric,
  required final String? keyId,
  required final String? unitId,
  required final int position,
  required final Money amount,
  required final Money ownerShare,
  required final List<ItemSource> sources,
  required final List<ItemConsumption> consumptions,
}) {
  factory ExerciseItem.fromJson(Map<String, Object?> json) => ExerciseItem(
    id: Json.string(json, 'id'),
    label: Json.string(json, 'label'),
    rubric: Json.string(json, 'rubric'),
    keyId: Json.stringOrNull(json, 'key_id'),
    unitId: Json.stringOrNull(json, 'unit_id'),
    position: Json.integer(json, 'position'),
    amount: Money.fromJson(json, 'amount'),
    ownerShare: Money.fromJson(json, 'owner_share'),
    sources: [
      for (final entry in Json.list(json['sources'], 'sources'))
        ItemSource.fromJson(Json.object(entry, 'source')),
    ],
    consumptions: [
      for (final entry in Json.list(json['consumptions'], 'consommations'))
        ItemConsumption.fromJson(Json.object(entry, 'consommation')),
    ],
  );

  bool get hasSupplierInvoice =>
      sources.any((source) => source.kind != SourceKind.expense);
}

class const Exercise({
  required final String id,
  required final String propertyId,
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final ExerciseStatus status,
  required final String jurisdiction,
  required final String? onlyLeaseId,
  required final bool prescriptionAcknowledged,
  required final DateTime? computedAt,
  required final DateTime? issuedAt,
  required final int lockVersion,
}) {
  factory Exercise.fromJson(Map<String, Object?> json) => Exercise(
    id: Json.string(json, 'id'),
    propertyId: Json.string(json, 'property_id'),
    periodStart: Json.day(json, 'period_start'),
    periodEnd: Json.day(json, 'period_end'),
    status: ExerciseStatus.parse(Json.string(json, 'status')),
    jurisdiction: Json.string(json, 'jurisdiction'),
    onlyLeaseId: Json.stringOrNull(json, 'only_lease_id'),
    prescriptionAcknowledged: Json.boolean(json, 'prescription_acknowledged'),
    computedAt: Json.dateOrNull(json, 'computed_at'),
    issuedAt: Json.dateOrNull(json, 'issued_at'),
    lockVersion: Json.integer(json, 'lock_version'),
  );

  DateTime get lastDay => periodEnd.subtract(const Duration(days: 1));
}

class const ExcludedLease(final String leaseId, final String reason) {
  factory ExcludedLease.fromJson(Map<String, Object?> json) =>
      ExcludedLease(Json.string(json, 'lease_id'), Json.string(json, 'reason'));

  String get label => switch (reason) {
    'flat_rate' => 'Bail au forfait de charges : non régularisé, la part reste au propriétaire.',
    'no_provision' =>
      'Bail sans provision de charges sur ce bien pendant la période.',
    _ => reason,
  };
}

class const ExerciseDetail({
  required final Exercise exercise,
  required final List<ExerciseItem> items,
  required final List<StatementSummary> statements,
  final List<ExcludedLease> excluded = const [],
}) {
  factory ExerciseDetail.fromJson(Map<String, Object?> json) => ExerciseDetail(
    exercise: Exercise.fromJson(json),
    items: [
      for (final entry in Json.list(json['items'], 'postes'))
        ExerciseItem.fromJson(Json.object(entry, 'poste')),
    ],
    statements: [
      for (final entry in Json.list(json['statements'], 'décomptes'))
        StatementSummary.fromJson(Json.object(entry, 'décompte')),
    ],
    excluded: [
      if (json['excluded_leases'] != null)
        for (final entry in Json.list(json['excluded_leases'], 'exclus'))
          ExcludedLease.fromJson(Json.object(entry, 'bail exclu')),
    ],
  );

  ExerciseDetail withExcluded(List<ExcludedLease> value) => ExerciseDetail(
    exercise: exercise,
    items: items,
    statements: statements,
    excluded: value,
  );

  bool get hasSupplierInvoice => items.any((item) => item.hasSupplierInvoice);

  List<StatementSummary> get failed => [
    for (final statement in statements)
      if (statement.status == StatementStatus.failed) statement,
  ];
}
