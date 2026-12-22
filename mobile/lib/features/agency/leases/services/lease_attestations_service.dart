import 'dart:typed_data';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../forms/date_field.dart';
import '../models/lease_attestation.dart';

class const LeaseAttestationsService(final ApiClient _api) {
  String _lease(String organization, String leaseId) =>
      '/org/${PathIds.uuid(organization)}/reporting/leases/'
      '${PathIds.uuid(leaseId)}/attestations';

  Future<LeaseAttestation?> latest(
    String organization,
    String leaseId,
    AttestationKind kind,
  ) async {
    final page = CursorPages.parse(
      await _api.get(
        _lease(organization, leaseId),
        query: {'type': kind.key, 'per_page': 1},
      ),
      'attestations',
      LeaseAttestation.tryParse,
    );
    return page.items.firstOrNull;
  }

  Future<LeaseAttestation> issue(
    String organization,
    String leaseId, {
    required String idempotencyKey,
    required AttestationKind kind,
    DateTime? periodStart,
    DateTime? periodEnd,
  }) async {
    final body = await _api.post(
      _lease(organization, leaseId),
      headers: {'Idempotency-Key': idempotencyKey},
      body: {
        'type': kind.key,
        if (kind == AttestationKind.rent) ...{
          'period_start': isoDay(periodStart!),
          'period_end': isoDay(periodEnd!),
        },
      },
    );
    final issued = LeaseAttestation.tryParse(Json.data(body, 'attestation'));
    if (issued == null) {
      throw const FormatException('Type d’attestation inconnu');
    }
    return issued;
  }

  Future<Uint8List> pdf(String organization, String attestationId) async =>
      (await _api.fetchFile(
        '/org/${PathIds.uuid(organization)}/reporting/attestations/'
        '${PathIds.uuid(attestationId)}/pdf',
        allowedContentTypes: ApiClient.pdfContentTypes,
      )).bytes;
}
