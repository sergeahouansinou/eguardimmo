import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';
import 'report_summary.dart';

enum ReportLineKind(final bool informative) {
  rentCalled(true),
  rentCollected(false),
  advance(false),
  fee(false),
  feeVat(false),
  works(false),
  payout(false),
  adjustment(false),
  arrears(true);

  static ReportLineKind parse(String value) => switch (value) {
    'rent_called' => rentCalled,
    'rent_collected' => rentCollected,
    'advance' => advance,
    'fee' => fee,
    'fee_vat' => feeVat,
    'works' => works,
    'payout' => payout,
    'adjustment' => adjustment,
    'arrears' => arrears,
    _ => throw FormatException('Nature de ligne inconnue : $value'),
  };
}

class const ReportLine({
  required final ReportLineKind kind,
  required final DateTime date,
  required final String label,
  required final Money amount,
  required final bool credit,
  final String? unitId,
  final String? mandateId,
}) {
  factory ReportLine.fromJson(Map<String, Object?> json) => ReportLine(
    kind: ReportLineKind.parse(Json.string(json, 'kind')),
    date: Json.day(json, 'date'),
    label: Json.string(json, 'label'),
    amount: Money.fromJson(json, 'amount'),
    credit: switch (Json.string(json, 'direction')) {
      'credit' => true,
      'debit' => false,
      final other => throw FormatException('Sens de ligne inconnu : $other'),
    },
    unitId: Json.stringOrNull(json, 'unit_id'),
    mandateId: Json.stringOrNull(json, 'mandate_id'),
  );

  int get signedMinor => credit ? amount.minor : -amount.minor;
}

class const ReportUnit({
  required final String id,
  required final String reference,
  required final String propertyName,
  required final List<String> tenants,
}) {
  factory ReportUnit.fromJson(Map<String, Object?> json) => ReportUnit(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    propertyName: Json.string(json, 'property_name'),
    tenants: Json.strings(json, 'tenants'),
  );

  String get name => '$propertyName · $reference';
}

class const ReportMandate({
  required final String id,
  required final String reference,
  required final String feeKind,
  final int? feeBasisPoints,
}) {
  factory ReportMandate.fromJson(Map<String, Object?> json) => ReportMandate(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    feeKind: Json.string(json, 'fee_kind'),
    feeBasisPoints: Json.integerOrNull(json, 'fee_basis_points'),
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

/// Chiffres d'un bien ; `null` quand le serveur n'attribue aucune ligne de ce
/// type à un bien (jamais un zéro inventé).
class const ReportUnitFigures({
  required final ReportUnit unit,
  required final Money collected,
  final Money? fees,
  final Money? works,
  final Money? net,
}) {}

class const ReportMovement({
  required final ReportLine line,
  final String? place,
}) {}

class const ReportDetail({
  required final ReportSummary summary,
  required final List<ReportMandate> mandates,
  required final List<ReportUnit> units,
  required final List<ReportReceipt> receipts,
  required final List<ReportLine> lines,
}) {
  factory ReportDetail.fromJson(Map<String, Object?> json) => ReportDetail(
    summary: ReportSummary.fromJson(json),
    mandates: [
      for (final entry in Json.list(json['mandates'], 'mandates'))
        ReportMandate.fromJson(Json.object(entry, 'mandat')),
    ],
    units: [
      for (final entry in Json.list(json['units'], 'units'))
        ReportUnit.fromJson(Json.object(entry, 'lot')),
    ],
    receipts: [
      for (final entry in Json.list(json['receipts'], 'receipts'))
        ReportReceipt.fromJson(Json.object(entry, 'quittance')),
    ],
    lines: [
      for (final entry in Json.list(json['lines'], 'lines'))
        ReportLine.fromJson(Json.object(entry, 'ligne')),
    ],
  );

  String get currency => summary.totals.payout.currency;

  Money _sum(Iterable<ReportLine> of, {bool outflow = false}) => Money(
    of.fold(
      0,
      (total, line) => total + (outflow ? -line.signedMinor : line.signedMinor),
    ),
    currency,
  );

  Iterable<ReportLine> _of(Set<ReportLineKind> kinds, {String? unitId}) =>
      lines.where(
        (line) =>
            kinds.contains(line.kind) &&
            (unitId == null || line.unitId == unitId),
      );

  Money get feesBeforeTax => _sum(_of({ReportLineKind.fee}), outflow: true);

  Money get feesTax => _sum(_of({ReportLineKind.feeVat}), outflow: true);

  DateTime? get payoutDate {
    final dates = [
      for (final line in _of({ReportLineKind.payout})) line.date,
    ];
    if (dates.isEmpty) return null;
    return dates.reduce((a, b) => a.isAfter(b) ? a : b);
  }

  double? get feeRatePercent {
    final single = mandates.length == 1 ? mandates.single : null;
    final points = single?.feeBasisPoints;
    return single?.feeKind == 'percentage' && points != null
        ? points / 100
        : null;
  }

  List<ReportUnitFigures> get unitFigures => [
    for (final unit in units) _figuresOf(unit),
  ];

  bool _attributed(Set<ReportLineKind> kinds) {
    final of = _of(kinds);
    return of.isEmpty || of.any((line) => line.unitId != null);
  }

  ReportUnitFigures _figuresOf(ReportUnit unit) {
    const feeKinds = {ReportLineKind.fee, ReportLineKind.feeVat};
    const workKinds = {ReportLineKind.works};
    final collected = _sum(
      _of({ReportLineKind.rentCollected}, unitId: unit.id),
    );
    final fees = _attributed(feeKinds)
        ? _sum(_of(feeKinds, unitId: unit.id), outflow: true)
        : null;
    final works = _attributed(workKinds)
        ? _sum(_of(workKinds, unitId: unit.id), outflow: true)
        : null;
    return ReportUnitFigures(
      unit: unit,
      collected: collected,
      fees: fees,
      works: works,
      net: fees == null || works == null
          ? null
          : Money(collected.minor - fees.minor - works.minor, currency),
    );
  }

  List<ReportMovement> get movements => [
    for (final line in lines)
      if (!line.kind.informative)
        ReportMovement(line: line, place: _placeOf(line)),
  ];

  String? _placeOf(ReportLine line) {
    for (final unit in units) {
      if (unit.id == line.unitId) return unit.name;
    }
    for (final mandate in mandates) {
      if (mandate.id == line.mandateId) return 'Mandat ${mandate.reference}';
    }
    return null;
  }
}
