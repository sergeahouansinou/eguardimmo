import '../../../core/state/async_view_model.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';

class SecurityViewModel(final AccountService _service, {super.logger})
    extends AsyncViewModel<SecuritySnapshot> {
  @override
  Future<SecuritySnapshot> fetch() => _service.security();

  /// Retire l'appareil de la liste une fois le serveur d'accord ; les erreurs
  /// remontent à l'écran (`guardedWrite`).
  Future<void> revokeDevice(MobileDevice device) async {
    await _service.revokeDevice(device.id);
    final current = state.dataOrNull;
    if (current == null) return;
    replaceData(
      current.withDevices([
        for (final item in current.devices)
          if (item.id != device.id) item,
      ]),
    );
  }
}
