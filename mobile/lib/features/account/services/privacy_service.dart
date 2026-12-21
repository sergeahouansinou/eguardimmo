import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/privacy_request.dart';

class const PrivacyService(final ApiClient _api) {
  Future<List<PrivacyRequest>> list() async => [
    for (final entry in Json.dataList(
      await _api.get('/privacy/requests'),
      'demandes',
    ))
      PrivacyRequest.fromJson(Json.object(entry, 'demande')),
  ];

  Future<PrivacyRequest> create(PrivacyKind kind) async =>
      PrivacyRequest.fromJson(
        Json.data(
          await _api.post('/privacy/requests', body: {'kind': kind.wire}),
          'demande',
        ),
      );

  Future<DownloadedFile> export(String id) => _api.fetchFile(
    '/privacy/requests/${PathIds.uuid(id)}/export',
    maxBytes: 20 * 1024 * 1024,
    allowedContentTypes: const {'application/json'},
  );
}
