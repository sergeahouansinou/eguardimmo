import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/analytics_models.dart';
import '../models/finance_models.dart';

class const AnalyticsQuery({
  required final String from,
  required final String to,
  final String? mandantId,
  final String? propertyId,
}) {
  Map<String, String> get parameters => {
    'from': from,
    'to': to,
    if (mandantId case final id?) 'mandant': PathIds.uuid(id),
    if (propertyId case final id?) 'property': PathIds.uuid(id),
  };

  @override
  bool operator ==(Object other) =>
      other is AnalyticsQuery &&
      other.from == from &&
      other.to == to &&
      other.mandantId == mandantId &&
      other.propertyId == propertyId;

  @override
  int get hashCode => Object.hash(from, to, mandantId, propertyId);
}

class const AnalyticsService(final ApiClient _api) {
  static const csvTypes = {'text/csv'};

  Future<AgencyAnalytics> analytics(
    String organization,
    AnalyticsQuery query,
  ) async => AgencyAnalytics.fromJson(
    Json.data(
      await _api.get(
        '${_base(organization)}/agency-analytics',
        query: query.parameters,
      ),
      'analytique',
    ),
  );

  Future<DownloadedFile> export(String organization, AnalyticsQuery query) =>
      _api.fetchFile(
        Uri(
          path: '${_base(organization)}/agency-analytics/export',
          queryParameters: query.parameters,
        ).toString(),
        allowedContentTypes: csvTypes,
      );

  Future<FinanceRevenueExpenses> revenueExpenses(
    String organization,
    String from,
    String to,
  ) async => FinanceRevenueExpenses.fromJson(
    Json.data(
      await _api.get(
        '${_base(organization)}/finance/revenue-expenses',
        query: {'from': from, 'to': to},
      ),
      'recettes et dépenses',
    ),
  );

  Future<FinanceOccupancy> occupancy(
    String organization,
    String from,
    String to,
  ) async => FinanceOccupancy.fromJson(
    Json.data(
      await _api.get(
        '${_base(organization)}/finance/occupancy',
        query: {'from': from, 'to': to},
      ),
      'occupation',
    ),
  );

  Future<FinanceAging> aging(String organization) async =>
      FinanceAging.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/finance/aging'),
          'balance âgée',
        ),
      );

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/reporting';
}
