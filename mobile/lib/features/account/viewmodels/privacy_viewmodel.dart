import '../../../core/services/api_client.dart';
import '../../../core/state/async_view_model.dart';
import '../models/privacy_request.dart';
import '../services/privacy_service.dart';

class PrivacyViewModel(final PrivacyService _service, {super.logger})
    extends AsyncViewModel<List<PrivacyRequest>> {
  bool _busy = false;

  bool get busy => _busy;

  @override
  Future<List<PrivacyRequest>> fetch() => _service.list();

  Future<PrivacyRequest> create(PrivacyKind kind) => _run(() async {
    final created = await _service.create(kind);
    replaceData([created, ...?state.dataOrNull]);
    return created;
  });

  Future<DownloadedFile> export(PrivacyRequest request) =>
      _run(() => _service.export(request.id));

  Future<T> _run<T>(Future<T> Function() action) async {
    _busy = true;
    notifySafely();
    try {
      return await action();
    } finally {
      _busy = false;
      notifySafely();
    }
  }
}
