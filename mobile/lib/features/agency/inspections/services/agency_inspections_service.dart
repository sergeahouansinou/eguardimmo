import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_remark.dart';
import '../models/inspection_row.dart';

/// États des lieux de l'espace agence. Le serveur ne stocke qu'un PDF et des
/// métadonnées : l'enregistrement part en multipart avec le PDF, la
/// correction d'un brouillon ne touche que les métadonnées, et la fiche est
/// relue après chaque écriture (la réponse n'est pas interprétée).
class const AgencyInspectionsService(final ApiClient _api) {
  static const maxPdfBytes = 10 * 1024 * 1024;
  static const maxPages = 10;
  static const pageSize = 100;

  Future<List<InspectionRow>> rows(
    String organization, {
    String? leaseId,
  }) async {
    final all = <InspectionRow>[];
    for (var page = 1; page <= maxPages; page++) {
      final result = parseInspectionRowsPage(
        await _api.get(
          '${_org(organization)}/reporting/inspections',
          query: {
            'page': page,
            'per_page': pageSize,
            'sort': 'date',
            'direction': 'desc',
            if (leaseId != null) 'lease': PathIds.uuid(leaseId),
          },
        ),
      );
      all.addAll(result.rows);
      if (page >= result.lastPage) return all;
    }
    throw const ListTruncatedException();
  }

  Future<Inspection> inspection(String organization, String id) async =>
      Inspection.fromJson(
        Json.data(await _api.get(_path(organization, id)), 'état des lieux'),
      );

  Future<List<InspectionRemark>> remarks(String organization, String id) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_path(organization, id)}/remarks',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'remarques',
          InspectionRemark.fromJson,
        ),
      );

  Future<Inspection> record(
    String organization,
    String leaseId,
    InspectionMeta meta,
    InspectionPdf pdf, {
    required String clientId,
  }) async => Inspection.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/leases/${PathIds.uuid(leaseId)}/inspections',
        body: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            pdf.bytes,
            filename: pdf.name,
            contentType: DioMediaType.parse('application/pdf'),
          ),
          'kind': meta.kind.key,
          'performed_on': Formatters.isoDate(meta.performedOn),
          'performed_by': meta.performer.key,
          if (meta.exitMatchesEntry case final matches?)
            'exit_matches_entry': matches ? '1' : '0',
          'client_id': clientId,
          for (var i = 0; i < meta.signatories.length; i++) ...{
            'signatories[$i][name]': meta.signatories[i].name,
            'signatories[$i][capacity]': meta.signatories[i].capacity,
            'signatories[$i][date]': Formatters.isoDate(
              meta.signatories[i].date,
            ),
          },
        }),
      ),
      'état des lieux',
    ),
  );

  Future<void> update(
    String organization,
    String id,
    InspectionMeta meta, {
    required int lockVersion,
  }) async {
    await _api.patch(
      _path(organization, id),
      body: {
        'lock_version': lockVersion,
        'performed_on': Formatters.isoDate(meta.performedOn),
        'performed_by': meta.performer.key,
        'signatories': [for (final s in meta.signatories) s.toJson()],
        if (meta.kind == InspectionKind.exit)
          'exit_matches_entry': meta.exitMatchesEntry,
      },
    );
  }

  Future<void> publish(String organization, String id) async {
    await _api.post('${_path(organization, id)}/publish');
  }

  Future<void> answerRemark(
    String organization,
    String remarkId,
    RemarkAnswerCommand command,
  ) async {
    await _api.post(
      '${_org(organization)}/inspection-remarks/${PathIds.uuid(remarkId)}/answer',
      body: {'answer': command.answer.key, 'body': command.body},
    );
  }

  Future<DownloadedFile> document(String organization, String id) =>
      _api.fetchFile(
        '${_path(organization, id)}/document',
        maxBytes: maxPdfBytes,
        allowedContentTypes: ApiClient.pdfContentTypes,
      );

  Future<Uint8List> remarkPhoto(String organization, String fileId) =>
      _api.download(
        '${_org(organization)}/inspection-remark-files/${PathIds.uuid(fileId)}',
      );

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  String _path(String organization, String id) =>
      '${_org(organization)}/inspections/${PathIds.uuid(id)}';
}
