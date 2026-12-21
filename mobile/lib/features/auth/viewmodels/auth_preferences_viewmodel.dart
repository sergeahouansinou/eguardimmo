import 'package:flutter/foundation.dart';

import '../../../core/services/api_client.dart';
import '../../../core/services/app_logger.dart';
import '../models/auth_country.dart';
import '../models/auth_language.dart';
import '../services/auth_preferences_service.dart';

class AuthPreferencesViewModel(
  final AuthPreferencesService _service,
  final ApiClient _api, {
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  AuthCountry _country = AuthCountries.byCode(null);
  AuthLanguage _language = AuthLanguage.fr;
  bool _disposed = false;
  String? _error;

  AuthCountry get country => _country;
  AuthLanguage get language => _language;
  String? get error => _error;

  Future<void> load() async {
    try {
      final stored = await _service.read();
      _country = stored.country;
      _language = stored.language;
      _api.acceptLanguage = _language.code;
    } on Exception catch (error, stack) {
      _logger.error('Préférences illisibles', error: error, stack: stack);
    }
    _notify();
  }

  Future<void> selectCountry(AuthCountry country) async {
    _country = country;
    _error = null;
    _notify();
    await _save(() => _service.saveCountry(country));
  }

  Future<void> selectLanguage(AuthLanguage language) async {
    _language = language;
    _api.acceptLanguage = language.code;
    _error = null;
    _notify();
    await _save(() => _service.saveLanguage(language));
  }

  Future<void> _save(Future<void> Function() write) async {
    try {
      await write();
    } on Exception catch (error, stack) {
      _logger.error('Préférence non enregistrée', error: error, stack: stack);
      _error = 'Ce choix n’a pas pu être enregistré sur l’appareil.';
      _notify();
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
