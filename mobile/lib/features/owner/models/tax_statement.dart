import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';

class const TaxStatementSummary({
  required final String id,
  required final int incomeYear,
  required final String status,
  required final bool hasPdf,
  final DateTime? publishedAt,
}) {
  factory TaxStatementSummary.fromJson(Map<String, Object?> json) =>
      TaxStatementSummary(
        id: Json.string(json, 'id'),
        incomeYear: Json.integer(json, 'income_year'),
        status: Json.string(json, 'status'),
        hasPdf: Json.boolean(json, 'has_pdf'),
        publishedAt: Json.dateOrNull(json, 'published_at'),
      );

  bool get isCurrent => status == 'published';
}

class const TaxLine({
  required final String code,
  required final String label,
  required final String status,
  required final Money rounded,
}) {
  factory TaxLine.fromJson(Map<String, Object?> json) => TaxLine(
    code: Json.string(json, 'code'),
    label: Json.string(json, 'label'),
    status: Json.string(json, 'status'),
    rounded: Money.fromJson(json, 'rounded'),
  );

  bool get isTotal => status == 'total';
}

class const TaxProperty({
  required final String name,
  required final List<TaxLine> lines,
}) {
  factory TaxProperty.fromJson(Map<String, Object?> json) => TaxProperty(
    name: Json.string(json, 'name'),
    lines: [
      for (final line in Json.list(json['lines'], 'lignes du bien'))
        TaxLine.fromJson(Json.object(line, 'ligne du bien')),
    ],
  );

  Money? amountOf(String code) {
    for (final line in lines) {
      if (line.code == code) return line.rounded;
    }
    return null;
  }
}

class const TaxMicro({
  required final Money baseAfterAllowance,
  required final Money realBase,
  required final Money threshold,
  required final int allowanceBp,
}) {
  factory TaxMicro.fromJson(Map<String, Object?> json) => TaxMicro(
    baseAfterAllowance: Money.fromJson(json, 'base_after_allowance'),
    realBase: Money.fromJson(json, 'real_base'),
    threshold: Money.fromJson(json, 'threshold'),
    allowanceBp: Json.integer(json, 'allowance_bp'),
  );

  bool get microIsBetter => baseAfterAllowance.minor < realBase.minor;

  bool get realIsBetter => !microIsBetter;
}

class const TaxStatement({
  required final TaxStatementSummary summary,
  required final List<TaxProperty> properties,
  required final List<TaxLine> totals,
  required final TaxMicro micro,
  required final List<String> warnings,
}) {
  factory TaxStatement.fromJson(Map<String, Object?> json) {
    final income = Json.child(json, 'income');
    return TaxStatement(
      summary: TaxStatementSummary.fromJson(json),
      properties: [
        for (final property in Json.list(income['properties'], 'biens'))
          TaxProperty.fromJson(Json.object(property, 'bien')),
      ],
      totals: [
        for (final line in Json.list(income['totals'], 'totaux'))
          TaxLine.fromJson(Json.object(line, 'total')),
      ],
      micro: TaxMicro.fromJson(Json.child(income, 'micro')),
      warnings: [
        for (final warning in Json.list(income['warnings'], 'avertissements'))
          ?Json.stringOrNull(Json.object(warning, 'avertissement'), 'message'),
      ],
    );
  }

  Money? totalOf(String code) {
    for (final line in totals) {
      if (line.code == code) return line.rounded;
    }
    return null;
  }

  int get incomeYear => summary.incomeYear;
}

class const TaxOverview({
  required final List<int> years,
  required final TaxStatement? statement,
}) {}
