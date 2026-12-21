import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/state/list_page.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/deposit_models.dart';
import '../models/documents_access.dart';
import '../models/documents_overview.dart';
import '../models/library_document.dart';

typedef LibrarySweep = ({List<LibraryDocument> items, bool truncated});

/// Bibliothèque de documents de l'agence. Aucune suppression côté API :
/// « archiver » retire un document de la liste active sans l'effacer.
class const AgencyDocumentsService(final ApiClient _api) {
  static const pageSize = CursorPages.pageSize;

  Future<ListPage<LibraryDocument>> library(
    String organization, {
    String? cursor,
    bool archived = false,
    DocumentSubject? subject,
  }) async {
    final page = CursorPages.parse(
      await _api.get(
        '${_org(organization)}/documents/library',
        query: {
          'per_page': pageSize,
          if (archived) 'archived': 1,
          if (subject != null) ...{
            'subject_type': subject.typeKey,
            'subject_id': PathIds.uuid(subject.id),
          },
          'cursor': ?cursor,
        },
      ),
      'bibliothèque',
      LibraryDocument.fromJson,
    );
    return ListPage(items: page.items, nextCursor: page.nextCursor);
  }

  /// Lit les pages actives jusqu'au plafond ; au-delà, la liste est signalée
  /// partielle au lieu d'être présentée comme complète.
  Future<LibrarySweep> activeDocuments(String organization) async {
    final items = <LibraryDocument>[];
    String? cursor;
    for (var page = 0; page < CursorPages.maxPages; page++) {
      final result = await library(organization, cursor: cursor);
      items.addAll(result.items);
      cursor = result.nextCursor;
      if (cursor == null) return (items: items, truncated: false);
    }
    return (items: items, truncated: true);
  }

  Future<DocumentsOverview> overview(String organization) async =>
      DocumentsOverview.fromJson(
        Json.object(
          await _api.get(
            '${_org(organization)}/reporting/documents',
            query: {'per_page': 1},
          ),
          'registre',
        ),
      );

  Future<DocumentsAccess> access(String organization) async =>
      DocumentsAccess.fromJson(
        Json.data(await _api.get('${_org(organization)}/roles'), 'droits'),
      );

  Future<LibraryDocument> deposit(
    String organization,
    DepositCommand command,
  ) async => _one(
    await _api.post(
      '${_org(organization)}/documents/library',
      body: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          command.bytes,
          filename: command.fileName,
          contentType: DioMediaType.parse(command.format.mimeType),
        ),
        'kind': command.kind.key,
        if (command.subject case final subject?) ...{
          'subject_type': subject.typeKey,
          'subject_id': PathIds.uuid(subject.id),
        },
        if (command.displayName case final name? when name.isNotEmpty)
          'display_name': name,
        if (command.description case final text? when text.isNotEmpty)
          'description': text,
        if (command.retentionUntil case final until?)
          'retention_until': Formatters.isoDate(until),
      }),
    ),
  );

  Future<LibraryDocument> archive(String organization, String id) async =>
      _one(await _api.post(_archivePath(organization, id)));

  Future<LibraryDocument> restore(String organization, String id) async =>
      _one(await _api.delete(_archivePath(organization, id)));

  static String downloadPath(String organization, String fileId) =>
      '${_org(organization)}/documents/files/${PathIds.uuid(fileId)}/download';

  static String _archivePath(String organization, String id) =>
      '${_org(organization)}/documents/library/${PathIds.uuid(id)}/archive';

  static String _org(String organization) =>
      '/org/${PathIds.segment(organization)}';

  LibraryDocument _one(Object? body) =>
      LibraryDocument.fromJson(Json.data(body, 'document'));
}
