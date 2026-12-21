import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../models/portfolio.dart';
import '../models/attestation.dart';

typedef LeaseSearch = ({List<AgencyLease> items, bool hasMore});

/// Attestations de loyer et de domicile d'un bail. La demande porte une
/// Idempotency-Key : un renvoi après coupure rend la même attestation.
class const AttestationsService(final ApiClient _api) {
  static const searchPageSize = 25;

  Future<LeaseSearch> searchLeases(String organization, String query) async {
    final page = CursorPages.parse(
      await _api.get(
        '/org/${PathIds.segment(organization)}/leases',
        query: {
          'per_page': searchPageSize,
          if (query.trim().isNotEmpty) 'q': query.trim(),
        },
      ),
      'baux',
      AgencyLease.fromJson,
    );
    return (items: page.items, hasMore: page.nextCursor != null);
  }

  Future<AgencyLease> lease(String organization, String id) async =>
      AgencyLease.fromJson(
        Json.data(
          await _api.get(
            '/org/${PathIds.segment(organization)}/leases/${PathIds.uuid(id)}',
          ),
          'bail',
        ),
      );

  Future<Attestation> issue(
    String organization,
    AttestationCommand command, {
    required String idempotencyKey,
  }) async {
    final body = await _api.post(
      '${_reporting(organization)}/leases/${PathIds.uuid(command.leaseId)}/attestations',
      body: command.toJson(),
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return Attestation.fromJson(Json.data(body, 'attestation'));
  }

  Future<List<Attestation>> attestations(
    String organization, {
    String? leaseId,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        leaseId == null
            ? '${_reporting(organization)}/attestations'
            : '${_reporting(organization)}/leases/${PathIds.uuid(leaseId)}/attestations',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      'attestations',
      Attestation.fromJson,
    ),
  );

  Future<DownloadedFile> pdf(String organization, String id) => _api.fetchFile(
    '${_reporting(organization)}/attestations/${PathIds.uuid(id)}/pdf',
    allowedContentTypes: ApiClient.pdfContentTypes,
  );

  String _reporting(String organization) =>
      '/org/${PathIds.segment(organization)}/reporting';
}
