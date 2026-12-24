import 'dart:typed_data';

import '../../../core/services/api_client.dart';
import '../../../core/utils/cursor_pages.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/owner_document.dart';
import '../models/tax_statement.dart';

class const OwnerPapersService(final ApiClient _api) {
  Future<List<OwnerDocument>> documents(String agencyId) =>
      _all('/owner/documents', agencyId, OwnerDocument.fromJson);

  Future<Uint8List> documentFile(String documentId, String mimeType) =>
      _api.download(
        '/owner/documents/${PathIds.uuid(documentId)}/download',
        allowedContentTypes: {mimeType},
      );

  Future<List<TaxStatementSummary>> taxStatements(String agencyId) =>
      _all('/owner/tax-statements', agencyId, TaxStatementSummary.fromJson);

  Future<TaxStatement> taxStatement(String statementId) async =>
      TaxStatement.fromJson(
        Json.data(
          await _api.get('/owner/tax-statements/${PathIds.uuid(statementId)}'),
          'récapitulatif fiscal',
        ),
      );

  Future<Uint8List> taxStatementPdf(String statementId) => _api.download(
    '/owner/tax-statements/${PathIds.uuid(statementId)}/pdf',
    allowedContentTypes: ApiClient.pdfContentTypes,
  );

  Future<List<T>> _all<T>(
    String path,
    String agencyId,
    T Function(Map<String, Object?> entry) read,
  ) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        path,
        query: {
          'agency': agencyId,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      path,
      read,
    ),
  );
}
