import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/utils/api_error_text.dart';
import '../models/login_result.dart';
import '../models/registration_profile.dart';
import '../models/social_credential.dart';
import '../services/auth_service.dart';
import '../services/social_sign_in.dart';
import 'session_viewmodel.dart';

enum LoginStage() {
  credentials,
  twoFactor,
}

class LoginViewModel(
  final AuthService _auth,
  final SessionViewModel _session, {
  final SocialSignIn? _social,
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  static const _genericFailure =
      'Connexion impossible pour le moment. Réessayez dans un instant.';

  LoginStage _stage = LoginStage.credentials;
  String? _challenge;
  bool _busy = false;
  bool _signedIn = false;
  bool _disposed = false;
  String? _error;
  Timer? _emailTimer;
  int _emailWait = 0;
  EmailCodeDelivery? _emailDelivery;
  bool _challengeExpired = false;

  LoginStage get stage => _stage;
  bool get busy => _busy;
  bool get signedIn => _signedIn;
  String? get error => _error;
  int get emailWait => _emailWait;
  EmailCodeDelivery? get emailDelivery => _emailDelivery;
  bool get challengeExpired => _challengeExpired;

  Future<void> submitCredentials(String email, String password) => _run(
    () async {
      final result = await _auth.login(email: email.trim(), password: password);
      await _handle(result);
    },
  );

  bool isSocialAvailable(SocialProvider provider) =>
      _social?.isAvailable(provider) ?? false;

  /// Connexion (ou inscription, avec [registerAs]) par un fournisseur natif.
  Future<void> signInWithSocial(
    SocialProvider provider, {
    RegistrationProfile? registerAs,
  }) => _run(() async {
    final social = _social;
    if (social == null) return;
    final SocialCredential? credential;
    try {
      credential = await social.authenticate(provider);
    } on SocialSignInFailure catch (failure) {
      _error = failure.message;
      return;
    }
    if (credential == null) return;
    await _handle(
      await _auth.loginWithSocial(
        provider: provider,
        credential: credential,
        registerAs: registerAs,
      ),
    );
  });

  /// Renvoie true si la saisie du code reçu par e-mail peut être proposée.
  /// Pendant l'attente, aucun nouvel envoi n'est demandé.
  Future<bool> requestEmailCode() async {
    if (_busy) return false;
    if (_emailWait > 0) {
      clearError();
      return _emailDelivery != null;
    }
    var sent = false;
    await _run(() async {
      final challenge = _challenge;
      if (challenge == null) {
        restart();
        return;
      }
      try {
        final delivery = await _auth.requestEmailCode(challenge);
        if (_disposed || challenge != _challenge) return;
        _emailDelivery = delivery;
        _wait(delivery.resendAfter);
        sent = true;
      } on ApiException catch (error) {
        if (!_disposed && challenge == _challenge && error.isRateLimited) {
          _wait(error.retryAfterSeconds ?? 0);
        }
        rethrow;
      }
    });
    return sent;
  }

  Future<void> submitCode(
    String value, {
    required bool recovery,
    bool email = false,
  }) => _run(() async {
    final challenge = _challenge;
    if (challenge == null) {
      restart();
      return;
    }
    final result = await _auth.completeTwoFactor(
      challenge: challenge,
      code: recovery || email ? null : value.trim(),
      recoveryCode: recovery ? value.trim() : null,
      emailCode: email ? value.trim() : null,
    );
    await _handle(result);
  });

  void clearError() {
    if (_error == null) return;
    _error = null;
    _notify();
  }

  void restart() {
    _stage = LoginStage.credentials;
    _challenge = null;
    _error = null;
    _resetSecondFactor();
    _notify();
  }

  Future<void> _handle(LoginResult result) async {
    switch (result) {
      case TwoFactorRequired(:final challenge):
        _resetSecondFactor();
        _challenge = challenge;
        _stage = LoginStage.twoFactor;
      case SignedInWithToken(:final token):
        final failure = await _session.signIn(token);
        if (failure == null) {
          _signedIn = true;
        } else {
          _error = failure;
        }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    _error = null;
    _notify();
    try {
      await action();
    } on ApiException catch (error) {
      _error = error.retryAfterSeconds == null
          ? error.message
          : ApiErrorText.of(error);
      if (error.fieldErrors.containsKey('challenge')) _challengeExpired = true;
    } on Exception catch (error, stack) {
      _logger.error('Connexion impossible', error: error, stack: stack);
      _error = _genericFailure;
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _resetSecondFactor() {
    _emailTimer?.cancel();
    _emailWait = 0;
    _emailDelivery = null;
    _challengeExpired = false;
  }

  void _wait(int seconds) {
    _emailTimer?.cancel();
    _emailWait = seconds;
    if (seconds <= 0) return;
    _emailTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _emailWait -= 1;
      if (_emailWait <= 0) timer.cancel();
      _notify();
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _emailTimer?.cancel();
    super.dispose();
  }
}
