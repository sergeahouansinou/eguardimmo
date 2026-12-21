import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/utils/api_error_text.dart';

/// Renvoi d'un e-mail : attente entre deux envois, plafond d'envois pour la
/// session d'écran, réponse toujours neutre (pas d'énumération de comptes).
class ResendViewModel(
  final Future<void> Function() _send, {
  required final String confirmation,
  final int cooldownSeconds = 60,
  final int maxSends = 5,
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  Timer? _timer;
  int _remaining = 0;
  int _sends = 1;
  bool _busy = false;
  bool _disposed = false;
  String? _notice;
  String? _error;

  int get remaining => _remaining;
  bool get limitReached => _sends >= maxSends;
  bool get canResend => _remaining == 0 && !_busy && !limitReached;
  String? get notice => _notice;
  String? get error => _error;

  void start() => _arm(cooldownSeconds);

  Future<void> resend() async {
    if (!canResend) return;
    _busy = true;
    _notice = null;
    _error = null;
    _notify();
    try {
      await _send();
      _sends += 1;
      _notice = confirmation;
      _arm(cooldownSeconds);
    } on ApiException catch (failure) {
      _error = ApiErrorText.of(failure);
      if (failure.isRateLimited) _sends = maxSends;
    } on Exception catch (failure, stack) {
      _logger.error('Renvoi d’e-mail', error: failure, stack: stack);
      _error = 'Renvoi impossible pour le moment. Réessayez dans un instant.';
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _arm(int seconds) {
    _timer?.cancel();
    _remaining = seconds;
    _notify();
    if (seconds == 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _remaining -= 1;
      if (_remaining <= 0) {
        _remaining = 0;
        timer.cancel();
      }
      _notify();
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
