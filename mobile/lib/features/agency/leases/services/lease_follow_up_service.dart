import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/media/media_paths.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/image_header.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../forms/date_field.dart';
import '../models/lease_enums.dart';
import '../models/lease_follow_up.dart';

class const LeaseFollowUpService(final ApiClient _api) {
  static const maxUploadBytes = 10 * 1024 * 1024;

  Future<List<LeaseDocument>> documents(String organization, String leaseId) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_lease(organization, leaseId)}/documents',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'pièces',
          LeaseDocument.fromJson,
        ),
      );

  Future<void> shareDocument(
    String organization,
    String leaseId, {
    required String storedFileId,
    required DocumentKind kind,
    String? partyId,
  }) async {
    await _api.post(
      '${_lease(organization, leaseId)}/documents',
      body: {
        'stored_file_id': PathIds.uuid(storedFileId),
        'kind': kind.key,
        'party_id': ?(partyId == null ? null : PathIds.uuid(partyId)),
      },
    );
  }

  Future<void> revokeDocument(
    String organization,
    String leaseId,
    String documentId,
  ) async {
    await _api.delete(
      '${_lease(organization, leaseId)}/documents/${PathIds.uuid(documentId)}',
    );
  }

  Future<List<NoticeRequest>> noticeRequests(
    String organization,
    String leaseId,
  ) async {
    final all = await CursorPages.collect(
      (cursor) async => CursorPages.parse(
        await _api.get(
          '${_org(organization)}/notice-requests',
          query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
        ),
        'demandes de congé',
        NoticeRequest.fromJson,
      ),
    );
    return [
      for (final request in all)
        if (request.leaseId == leaseId) request,
    ];
  }

  Future<void> acknowledgeNotice(
    String organization,
    String requestId,
    DateTime receivedOn,
  ) async {
    await _api.post(
      '${_org(organization)}/notice-requests/${PathIds.uuid(requestId)}/acknowledge',
      body: {'received_on': isoDay(receivedOn)},
    );
  }

  Future<InsuranceOverview> insurance(
    String organization,
    String leaseId,
  ) async => InsuranceOverview.fromJson(
    Json.data(
      await _api.get('${_lease(organization, leaseId)}/insurance'),
      'assurance',
    ),
  );

  Future<void> acceptInsurance(String organization, String submissionId) =>
      _decide(organization, submissionId, 'accept', null);

  Future<void> rejectInsurance(
    String organization,
    String submissionId, {
    required InsuranceRejection reason,
    String? note,
  }) => _decide(organization, submissionId, 'reject', {
    'reason': reason.key,
    'note': note,
  });

  Future<void> remindInsurance(String organization, String leaseId) async {
    await _api.post('${_lease(organization, leaseId)}/insurance/reminder');
  }

  Future<String> uploadFile(
    String organization,
    String leaseId,
    Uint8List bytes,
  ) async {
    final header = ImageHeaders.parse(bytes);
    if (header == null) {
      throw const FileRejectedException(
        'Ce fichier n’est pas une image JPEG, PNG ou WebP.',
      );
    }
    if (bytes.length > maxUploadBytes) {
      throw const FileRejectedException(
        'Ce fichier dépasse 10 Mo : choisissez une image plus légère.',
      );
    }
    final body = await _api.post(
      '${_org(organization)}/documents/files',
      body: FormData.fromMap({
        'subject_type': 'lease',
        'subject_id': PathIds.uuid(leaseId),
        'category': 'supporting',
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'piece.${header.format.name}',
          contentType: DioMediaType.parse(header.format.mimeType),
        ),
      }),
    );
    return PathIds.uuid(Json.string(Json.data(body, 'fichier'), 'id'));
  }

  String filePath(String organization, String fileId) =>
      MediaPaths.orgDocument(organization, fileId);

  String contractPath(String organization, String leaseId) =>
      '${_lease(organization, leaseId)}/contract';

  String noticeProofPath(String organization, String requestId) =>
      '${_org(organization)}/notice-requests/${PathIds.uuid(requestId)}/proof';

  String insuranceDownloadPath(String organization, String submissionId) =>
      '${_org(organization)}/insurance-submissions/${PathIds.uuid(submissionId)}/download';

  Future<void> _decide(
    String organization,
    String submissionId,
    String action,
    Object? body,
  ) async {
    await _api.post(
      '${_org(organization)}/insurance-submissions/${PathIds.uuid(submissionId)}/$action',
      body: body,
    );
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  String _lease(String organization, String leaseId) =>
      '${_org(organization)}/leases/${PathIds.uuid(leaseId)}';
}
