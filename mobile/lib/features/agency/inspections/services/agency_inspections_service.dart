import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_element.dart';
import '../models/inspection_remark.dart';
import '../models/inspection_row.dart';
import 'inspection_photo_cache.dart';

/// États des lieux de l'espace agence : brouillon créé sur le bail, éléments
/// ajoutés pièce par pièce, clôture avec le PDF signé, publication et envoi.
/// Chaque écriture rend la ressource à jour ; les écrans relisent la fiche.
class AgencyInspectionsService(
  final ApiClient _api, {
  final InspectionPhotoCache? photoCache,
}) {
  InspectionPhotoCache get cache => photoCache ?? InspectionPhotoCache.shared;

  static const maxPdfBytes = 10 * 1024 * 1024;
  static const maxPages = 10;
  static const pageSize = 100;

  Future<List<InspectionRow>> rows(
    String organization, {
    String? leaseId,
    InspectionKind? kind,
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
            if (kind != null) 'kind': kind.key,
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

  Future<Inspection> createDraft(
    String organization,
    InspectionDraft draft, {
    required String clientId,
  }) async => Inspection.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/leases/${PathIds.uuid(draft.leaseId)}/inspections',
        body: {
          'kind': draft.kind.key,
          'performed_on': Formatters.isoDate(draft.performedOn),
          'performed_by': draft.performer.key,
          'exit_matches_entry': ?draft.exitMatchesEntry,
          if (draft.notes.trim().isNotEmpty) 'notes': draft.notes.trim(),
          'client_id': clientId,
        },
      ),
      'état des lieux',
    ),
  );

  Future<InspectionElement> addElement(
    String organization,
    String id,
    ElementDraft draft, {
    required String clientId,
  }) async {
    final element = InspectionElement.fromJson(
      Json.data(
        await _api.post(
          '${_path(organization, id)}/elements',
          body: FormData.fromMap({
            'zone': draft.zone,
            'type': draft.type,
            'condition': draft.condition.key,
            if (draft.comment.trim().isNotEmpty)
              'comment': draft.comment.trim(),
            if (draft.meterReading.trim().isNotEmpty)
              'meter_reading': draft.meterReading.trim().replaceFirst(',', '.'),
            'client_id': clientId,
            for (var i = 0; i < draft.photos.length; i++)
              'photos[$i]': MultipartFile.fromBytes(
                draft.photos[i].bytes,
                filename: draft.photos[i].name,
              ),
          }),
        ),
        'élément',
      ),
    );
    for (var i = 0; i < element.photos.length && i < draft.photos.length; i++) {
      cache.put(organization, element.photos[i].id, draft.photos[i].bytes);
    }
    return element;
  }

  Future<Inspection> close(
    String organization,
    String id,
    CloseCommand command,
  ) async => Inspection.fromJson(
    Json.data(
      await _api.post(
        '${_path(organization, id)}/close',
        body: FormData.fromMap({
          'lock_version': command.lockVersion,
          'file': MultipartFile.fromBytes(
            command.pdf.bytes,
            filename: command.pdf.name,
            contentType: DioMediaType.parse('application/pdf'),
          ),
          for (var i = 0; i < command.signatories.length; i++) ...{
            'signatories[$i][name]': command.signatories[i].name,
            'signatories[$i][capacity]': command.signatories[i].capacity,
            'signatories[$i][date]': Formatters.isoDate(
              command.signatories[i].date,
            ),
            'signatories[$i][outcome]': command.signatories[i].outcome.key,
            'signatories[$i][refusal_reason]':
                ?command.signatories[i].refusalReason,
          },
          'client[first_name]': command.client.firstName,
          'client[last_name]': command.client.lastName,
          'client[email]': command.client.email,
          if (command.identityPhoto case final photo?)
            'identity_photo': MultipartFile.fromBytes(
              photo.bytes,
              filename: photo.name,
            ),
        }),
      ),
      'état des lieux',
    ),
  );

  Future<void> publish(String organization, String id) async {
    await _api.post('${_path(organization, id)}/publish');
  }

  Future<void> send(String organization, String id, String email) async {
    await _api.post('${_path(organization, id)}/send', body: {'email': email});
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

  /// Les photos sont servies une fois : la copie mémoire évite de retélécharger
  /// (limite de 30 par minute) ce qui vient d'être pris ou déjà affiché.
  Future<Uint8List> elementPhoto(String organization, String photoId) async {
    final known = cache.get(organization, photoId);
    if (known != null) return known;
    final bytes = await _api.download(
      '${_org(organization)}/inspection-element-photos/${PathIds.uuid(photoId)}',
    );
    cache.put(organization, photoId, bytes);
    return bytes;
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  String _path(String organization, String id) =>
      '${_org(organization)}/inspections/${PathIds.uuid(id)}';
}
