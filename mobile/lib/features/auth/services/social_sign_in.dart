import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/config/app_config.dart';
import '../models/social_credential.dart';

class const SocialSignInFailure(final String message) implements Exception {}

/// Connexion par un fournisseur d'identité natif. `null` : l'utilisateur a
/// annulé ; une panne remonte en [SocialSignInFailure], jamais en silence.
abstract interface class SocialSignIn() {
  bool isAvailable(SocialProvider provider);

  Future<SocialCredential?> authenticate(SocialProvider provider);
}

class PlatformSocialSignIn(final AppConfig _config) implements SocialSignIn {
  static const _genericFailure =
      'La connexion avec ce fournisseur a échoué. Réessayez dans un instant.';

  final Random _random = Random.secure();

  @override
  bool isAvailable(SocialProvider provider) => switch (provider) {
    SocialProvider.google => _config.googleClientId.isNotEmpty,
    SocialProvider.apple => _config.appleSignInEnabled,
  };

  @override
  Future<SocialCredential?> authenticate(SocialProvider provider) async {
    if (!isAvailable(provider)) {
      throw const SocialSignInFailure(
        'Ce mode de connexion n’est pas disponible pour le moment.',
      );
    }
    try {
      return switch (provider) {
        SocialProvider.google => await _google(),
        SocialProvider.apple => await _apple(),
      };
    } on SocialSignInFailure {
      rethrow;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw const SocialSignInFailure(_genericFailure);
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      throw const SocialSignInFailure(_genericFailure);
    } on Exception {
      throw const SocialSignInFailure(_genericFailure);
    }
  }

  Future<SocialCredential?> _google() async {
    final nonce = _nonce();
    final google = GoogleSignIn.instance;
    await google.initialize(
      clientId: _config.googleClientId,
      serverClientId: _config.googleServerClientId.isEmpty
          ? null
          : _config.googleServerClientId,
      nonce: nonce,
    );
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const SocialSignInFailure(_genericFailure);
    }
    return SocialCredential(
      idToken: idToken,
      nonce: nonce,
      fullName: account.displayName,
    );
  }

  Future<SocialCredential?> _apple() async {
    final nonce = _nonce();
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: const [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: sha256.convert(utf8.encode(nonce)).toString(),
    );
    final idToken = credential.identityToken;
    if (idToken == null || idToken.isEmpty) {
      throw const SocialSignInFailure(_genericFailure);
    }
    final name = [
      credential.givenName,
      credential.familyName,
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    return SocialCredential(
      idToken: idToken,
      nonce: nonce,
      authorizationCode: credential.authorizationCode,
      fullName: name.isEmpty ? null : name,
    );
  }

  String _nonce() =>
      base64UrlEncode(List<int>.generate(32, (_) => _random.nextInt(256)))
          .replaceAll('=', '');
}
