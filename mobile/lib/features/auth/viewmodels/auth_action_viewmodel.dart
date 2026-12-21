import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/utils/api_error_text.dart';

/// Une action d'écran d'authentification : un seul envoi à la fois, l'échec
/// devient un message (champ par champ pour une erreur de validation), jamais
/// un silence.
abstract class AuthActionViewModel({final AppLogger logger = const AppLogger()})
    extends ChangeNotifier {
  static const genericFailure =
      'Opération impossible pour le moment. Réessayez dans un instant.';

  bool _busy = false;
  bool _disposed = false;
  String? _error;
  bool _rateLimited = false;
  Map<String, String> _fieldErrors = const {};

  bool get busy => _busy;
  String? get error => _error;
  bool get rateLimited => _rateLimited;

  String? fieldError(String field) => _fieldErrors[field];

  @protected
  Future<bool> run(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    _rateLimited = false;
    _fieldErrors = const {};
    notify();
    try {
      await action();
      return true;
    } on ApiException catch (failure) {
      if (failure.isValidation && failure.fieldErrors.isNotEmpty) {
        _fieldErrors = {
          for (final entry in failure.fieldErrors.entries)
            if (entry.value.isNotEmpty) entry.key: entry.value.first,
        };
      } else {
        _error = ApiErrorText.of(failure);
        _rateLimited = failure.isRateLimited;
      }
      return false;
    } on Exception catch (failure, stack) {
      logger.error('Action d’authentification', error: failure, stack: stack);
      _error = genericFailure;
      return false;
    } finally {
      _busy = false;
      notify();
    }
  }

  @protected
  void fail(String message) {
    _error = message;
    notify();
  }

  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
