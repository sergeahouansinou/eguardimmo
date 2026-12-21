import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/mandant.dart';
import '../models/mandant_statement.dart';
import '../models/mandate_overview.dart';
import '../models/termination_preview.dart';

/// Vues calculées par le serveur (module Reporting) : le montant à reverser,
/// l'aperçu de clôture et le relevé ne sont jamais recalculés sur le téléphone.
class const MandatesReportingService(final ApiClient _api) {
  static const pageSize = 100;
  static const maxPages = 10;

  Future<List<MandantRow>> mandants(String organization) async {
    final rows = <MandantRow>[];
    for (var page = 1; page <= maxPages; page++) {
      final root = Json.object(
        await _api.get(
          '${_reporting(organization)}/mandants',
          query: {'page': page, 'per_page': pageSize},
        ),
        'mandants',
      );
      rows.addAll([
        for (final row in Json.dataList(root, 'mandants'))
          MandantRow.fromJson(Json.object(row, 'mandant')),
      ]);
      final meta = Json.child(root, 'meta');
      if (page >= Json.integer(meta, 'last_page')) return rows;
    }
    throw const ListTruncatedException();
  }

  Future<MandantOverview> mandantOverview(
    String organization,
    String id,
  ) async => MandantOverview.fromJson(
    Json.data(
      await _api.get(
        '${_reporting(organization)}/mandants/${PathIds.uuid(id)}',
      ),
      'mandant',
    ),
  );

  Future<MandateOverview> mandateOverview(
    String organization,
    String id,
  ) async => MandateOverview.fromJson(
    Json.data(
      await _api.get(
        '${_reporting(organization)}/mandates/${PathIds.uuid(id)}',
      ),
      'vue d’ensemble du mandat',
    ),
  );

  Future<TerminationPreview> terminationPreview(
    String organization,
    String id, {
    required DateTime noticeGivenOn,
    required DateTime effectiveOn,
  }) async => TerminationPreview.fromJson(
    Json.data(
      await _api.get(
        '${_reporting(organization)}/mandates/${PathIds.uuid(id)}/termination-preview',
        query: {
          'notice_given_on': Formatters.isoDate(noticeGivenOn),
          'effective_on': Formatters.isoDate(effectiveOn),
        },
      ),
      'aperçu de clôture',
    ),
  );

  Future<MandantStatement> statement(
    String organization,
    String mandantId, {
    required DateTime from,
    required DateTime to,
  }) async => MandantStatement.fromJson(
    Json.object(
      await _api.get(
        '${_reporting(organization)}/mandants/${PathIds.uuid(mandantId)}/statement',
        query: {'from': Formatters.isoDate(from), 'to': Formatters.isoDate(to)},
      ),
      'relevé',
    ),
  );

  String _reporting(String organization) =>
      '/org/${PathIds.segment(organization)}/reporting';
}
