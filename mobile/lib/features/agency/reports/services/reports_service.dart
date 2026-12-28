import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/management_report.dart';
import '../models/report_commands.dart';
import '../models/report_detail.dart';
import '../models/report_enums.dart';
import '../models/reports_board.dart';

/// Comptes rendus de gestion : chaque écriture porte l'Idempotency-Key, la
/// `lock_version` quand le serveur l'exige, et la fiche est relue ensuite par
/// l'appelant. Aucun montant ni statut n'est calculé ici.
class const ReportsService(final ApiClient _api) {
  static const maxPdfBytes = 20 * 1024 * 1024;

  Future<ReportsList> reports(
    String organization, {
    ReportStatus? status,
    DateTime? from,
    DateTime? to,
    String? mandantId,
  }) async {
    ReportsDue? due;
    final items = await CursorPages.collect((cursor) async {
      final body = await _api.get(
        '${_org(organization)}/management-reports',
        query: {
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
          if (status != null) 'status': status.key,
          if (from != null) 'from': Formatters.isoDate(from),
          if (to != null) 'to': Formatters.isoDate(to),
          if (mandantId != null) 'mandant': PathIds.uuid(mandantId),
        },
      );
      if (cursor == null) {
        final meta = Json.childOrNull(
          Json.object(body, 'comptes rendus'),
          'meta',
        );
        final raw = meta == null ? null : Json.childOrNull(meta, 'due');
        due = raw == null ? null : ReportsDue.fromJson(raw);
      }
      return CursorPages.parse(
        body,
        'comptes rendus',
        ManagementReport.fromJson,
      );
    });
    return ReportsList(reports: items, due: due);
  }

  Future<ReportDetail> report(String organization, String id) async =>
      ReportDetail.fromJson(
        Json.data(await _api.get(_path(organization, id)), 'compte rendu'),
      );

  Future<ReportsBoard> board(
    String organization,
    DateTime from,
    DateTime to,
  ) async => ReportsBoard.fromJson(
    Json.data(
      await _api.get(
        '${_org(organization)}/management-reports/overview',
        query: {'from': Formatters.isoDate(from), 'to': Formatters.isoDate(to)},
      ),
      'tableau des comptes rendus',
    ),
  );

  Future<List<OutcomeOfCreation>> create(
    String organization,
    NewReportCommand command, {
    required String idempotencyKey,
  }) async {
    final body = await _api.post(
      '${_org(organization)}/management-reports',
      body: command.toJson(),
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return [
      for (final entry in Json.dataList(body, 'création'))
        _outcome(Json.object(entry, 'résultat')),
    ];
  }

  Future<void> update(
    String organization,
    String id,
    UpdateReportCommand command, {
    required int lockVersion,
  }) async {
    await _api.patch(
      _path(organization, id),
      body: {
        'lock_version': lockVersion,
        'sections': [for (final section in command.sections) section.key],
        'options': command.options.toJson(),
        'notify': command.notify,
      },
    );
  }

  Future<void> generate(String organization, String id, String key) =>
      _post('${_path(organization, id)}/generate', null, key);

  Future<void> discard(String organization, String id, String key) =>
      _post('${_path(organization, id)}/discard', null, key);

  Future<void> publish(
    String organization,
    String id,
    String key, {
    DateTime? scheduledFor,
  }) => _post('${_path(organization, id)}/publish', {
    if (scheduledFor case final moment?)
      'scheduled_for': moment.toUtc().toIso8601String(),
  }, key);

  Future<void> unschedule(String organization, String id) async {
    await _api.delete('${_path(organization, id)}/schedule');
  }

  Future<String> rectify(
    String organization,
    String id,
    String reason,
    String key,
  ) async {
    final body = await _api.post(
      '${_path(organization, id)}/rectify',
      body: {'reason': reason},
      headers: {'Idempotency-Key': key},
    );
    return Json.string(Json.data(body, 'rectificatif'), 'id');
  }

  Future<DownloadedFile> pdf(String organization, String id) => _api.fetchFile(
    '${_path(organization, id)}/pdf',
    maxBytes: maxPdfBytes,
    allowedContentTypes: ApiClient.pdfContentTypes,
  );

  Future<DownloadedFile> linesCsv(String organization, String id) =>
      _api.fetchFile(
        '${_path(organization, id)}/lines.csv',
        allowedContentTypes: const {'text/csv'},
      );

  Future<DownloadedFile> statementCsv(
    String organization,
    String mandantId, {
    required DateTime from,
    required DateTime to,
  }) => _api.fetchFile(
    Uri(
      path:
          '${_org(organization)}/mandants/${PathIds.uuid(mandantId)}/statement',
      queryParameters: {
        'from': Formatters.isoDate(from),
        'to': Formatters.isoDate(to),
        'format': 'csv',
      },
    ).toString(),
    allowedContentTypes: const {'text/csv'},
  );

  OutcomeOfCreation _outcome(Map<String, Object?> json) {
    final report = Json.childOrNull(json, 'report');
    final error = Json.childOrNull(json, 'error');
    return OutcomeOfCreation(
      mandantId: Json.string(json, 'mandant_id'),
      outcome: Json.string(json, 'outcome'),
      reportId: report == null ? null : Json.string(report, 'id'),
      errorDetail: error == null ? null : Json.stringOrNull(error, 'detail'),
    );
  }

  Future<void> _post(String path, Object? body, String key) async {
    await _api.post(path, body: body, headers: {'Idempotency-Key': key});
  }

  String _org(String organization) =>
      '/org/${PathIds.segment(organization)}/reporting';

  String _path(String organization, String id) =>
      '${_org(organization)}/management-reports/${PathIds.uuid(id)}';
}
