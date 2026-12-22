import 'package:flutter/foundation.dart';

import '../../../core/services/app_logger.dart';
import '../models/appearance_mode.dart';
import '../services/appearance_service.dart';

class AppearanceViewModel(
  final AppearanceService _service, {
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  AppearanceMode _mode = AppearanceMode.system;
  bool _disposed = false;

  AppearanceMode get mode => _mode;

  Future<void> load() async {
    try {
      _mode = await _service.read();
    } on Exception catch (error, stack) {
      _logger.error('Apparence illisible', error: error, stack: stack);
    }
    _notify();
  }

  /// Renvoie faux quand le choix n'a pas pu être gardé sur l'appareil.
  Future<bool> select(AppearanceMode mode) async {
    _mode = mode;
    _notify();
    try {
      await _service.save(mode);
      return true;
    } on Exception catch (error, stack) {
      _logger.error('Apparence non enregistrée', error: error, stack: stack);
      return false;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
