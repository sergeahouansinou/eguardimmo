import '../../../core/state/async_view_model.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';

/// Les écritures laissent remonter l'ApiException : l'écran les range avec
/// `guardedWrite` (preuve d'identité comprise).
class DevicesViewModel(final AccountService _service, {super.logger})
    extends AsyncViewModel<List<MobileDevice>> {
  bool _busy = false;

  bool get busy => _busy;

  @override
  Future<List<MobileDevice>> fetch() => _service.devices();

  Future<void> revoke(MobileDevice device) => _guarded(() async {
    await _service.revokeDevice(device.id);
    final current = state.dataOrNull;
    if (current != null && !device.current) {
      replaceData([
        for (final item in current)
          if (item.id != device.id) item,
      ]);
    }
  });

  Future<int> revokeOthers() => _guarded(() async {
    final count = await _service.revokeOtherDevices();
    final current = state.dataOrNull;
    if (current != null) {
      replaceData([
        for (final item in current)
          if (item.current) item,
      ]);
    }
    return count;
  });

  Future<T> _guarded<T>(Future<T> Function() action) async {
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
