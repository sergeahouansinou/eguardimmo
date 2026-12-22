import 'dart:typed_data';

import '../../../core/services/api_client.dart';
import '../../../core/utils/cursor_pages.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/insurance_submission.dart';
import '../models/lease_document.dart';
import '../models/tenant_inspection.dart';
import '../models/tenant_lease.dart';
import '../models/tenant_lease_detail.dart';

class const TenantLeasesService(final ApiClient _api) {
  Future<List<TenantLease>> leases() => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '/tenant/leases',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      '/tenant/leases',
      TenantLease.fromJson,
    ),
  );

  Future<TenantLeaseDetail> lease(String id) async =>
      TenantLeaseDetail.fromJson(
        Json.data(await _api.get('/tenant/leases/${PathIds.uuid(id)}'), 'bail'),
      );

  Future<List<LeaseDocument>> documents(String leaseId) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '/tenant/leases/${PathIds.uuid(leaseId)}/documents',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      'documents du bail',
      LeaseDocument.fromJson,
    ),
  );

  Future<Uint8List> documentFile(
    String leaseId,
    String documentId,
    String mimeType,
  ) => _api.download(
    '/tenant/leases/${PathIds.uuid(leaseId)}/documents/${PathIds.uuid(documentId)}/download',
    allowedContentTypes: {mimeType},
  );

  Future<List<TenantInspection>> inspections() => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '/tenant/inspections',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      '/tenant/inspections',
      TenantInspection.fromJson,
    ),
  );

  Future<List<InsuranceSubmission>> insuranceSubmissions(String leaseId) async {
    final body = Json.data(
      await _api.get('/tenant/leases/${PathIds.uuid(leaseId)}/insurance'),
      'assurance',
    );
    return [
      for (final item in Json.list(body['submissions'], 'dépôts d’assurance'))
        InsuranceSubmission.fromJson(Json.object(item, 'dépôt d’assurance')),
    ];
  }

  Future<DownloadedFile> inspectionFile(String id) => _api.fetchFile(
    '/tenant/inspections/${PathIds.uuid(id)}/document',
    allowedContentTypes: ApiClient.pdfContentTypes,
  );

  Future<DownloadedFile> insuranceFile(String id) => _api.fetchFile(
    '/tenant/insurance-submissions/${PathIds.uuid(id)}/download',
    allowedContentTypes: ApiClient.attachmentContentTypes,
  );
}
