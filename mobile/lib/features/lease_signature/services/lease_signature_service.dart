import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../models/lease_signature.dart';

class const LeaseSignatureService(final ApiClient _api) {
  static const _base = '/tenant/lease-signatures';
  static const _maxPdfBytes = 25 * 1024 * 1024;

  Future<LeaseSignature> detail(String id) async => LeaseSignature.fromJson(
    Json.data(await _api.get('$_base/$id'), '$_base/$id'),
  );

  /// Le document à signer le plus ancien, ou null quand rien n'attend.
  Future<LeaseSignature?> oldestPending() async {
    final rows =
        Json.dataList(await _api.get(_base), _base)
            .map(
              (row) => LeaseSignatureSummary.fromJson(Json.object(row, _base)),
            )
            .where((row) => row.status == SignatureStatus.pending)
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return rows.isEmpty ? null : detail(rows.first.id);
  }

  Future<DownloadedFile> document(String id) => _api.fetchFile(
    '$_base/$id/document',
    maxBytes: _maxPdfBytes,
    allowedContentTypes: ApiClient.pdfContentTypes,
  );

  Future<LeaseSignature> sign(String id, {required String documentSha256}) =>
      _decide(id, 'signature', {
        'agree': true,
        'signature_kind': 'typed_name',
        'document_sha256': documentSha256,
      });

  Future<LeaseSignature> refuse(
    String id, {
    required RefusalReason reason,
    String? note,
  }) => _decide(id, 'refusal', {
    'reason': reason.code,
    if (note != null && note.isNotEmpty) 'note': note,
  });

  Future<LeaseSignature> _decide(
    String id,
    String action,
    Map<String, Object?> body,
  ) async {
    final path = '$_base/$id/$action';
    return LeaseSignature.fromJson(
      Json.data(await _api.post(path, body: body), path),
    );
  }
}
