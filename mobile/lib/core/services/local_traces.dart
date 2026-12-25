import 'package:flutter_map/flutter_map.dart';

import '../../features/auth/viewmodels/session_viewmodel.dart';
import 'app_logger.dart';
import 'picker_copies.dart';

/// Traces du compte laissées sur l'appareil par des composants tiers : effacées
/// à chaque passage à l'état déconnecté, y compris au lancement sans session.
class LocalTraces({
  final Future<void> Function()? _purgeCopies,
  final Future<void> Function() _clearMapTiles = _clearTileCache,
  final AppLogger _logger = const AppLogger(),
}) {
  bool _signedOut = false;

  Future<void> bind(SessionState session) async {
    final signedOut = session is SignedOut;
    if (signedOut == _signedOut) return;
    _signedOut = signedOut;
    if (!signedOut) return;
    await (_purgeCopies ?? PickerCopies.instance.purge)();
    try {
      await _clearMapTiles();
    } on Object catch (error, stack) {
      _logger.error('Cache de carte non vidé', error: error, stack: stack);
    }
  }

  static Future<void> _clearTileCache() =>
      BuiltInMapCachingProvider.getOrCreateInstance().destroy(
        deleteCache: true,
      );
}
