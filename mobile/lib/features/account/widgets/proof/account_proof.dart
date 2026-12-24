import 'package:flutter/widgets.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/reauth/reauth_guard.dart';
import '../../../../core/reauth/reauth_service.dart';
import '../../../../core/state/async_view_model.dart';
import '../../models/security_overview.dart';
import '../../services/account_service.dart';
import 'proof_sheet.dart';

/// Exécute une écriture sensible de la sécurité du compte (ADR 0045, preuve
/// liée au jeton).
///
/// - Compte sans double authentification et mot de passe saisi dans le
///   formulaire : le mot de passe est prouvé d'abord, la fenêtre de 10
///   minutes couvre ensuite l'écriture. Un refus donne
///   [wrongPasswordCode] sans rien écrire.
/// - Sinon l'écriture part ; si le serveur exige une preuve
///   (`reauthentication_required`), la feuille de preuve s'ouvre (code avec la
///   2FA, mot de passe sans) puis l'écriture est rejouée une seule fois.
///
/// [runFresh] et [runWithCode] exigent au contraire une preuve fraîche avant
/// l'écriture, sans jamais s'appuyer sur une preuve récente du serveur.
class const AccountProof(final AccountService _service) {
  static const passwordKey = 'proof_password';
  static const codeKey = 'proof_code';
  static const wrongPasswordCode = 'reauthentication_invalid';
  static const wrongPassword = 'Mot de passe incorrect.';
  static const wrongCode = 'Code invalide ou expiré. Réessayez.';
  static const codeRejected =
      'Code incorrect ou déjà utilisé. Attendez le prochain code de votre application, puis réessayez.';
  static const securityChanged =
      'La sécurité de votre compte a changé. Rouvrez cet écran puis réessayez.';
  static const noPasswordMessage =
      'Votre compte n’a pas de mot de passe : définissez-en un avec « Mot de passe oublié ? » avant cette action.';

  Future<GuardedOutcome> run<T extends Object>(
    BuildContext context,
    Future<T> Function() action, {
    String? password,
  }) async {
    final loaded = await guardedWrite<SecurityOverview>(
      context,
      _service.overview,
    );
    if (loaded is! GuardedDone<SecurityOverview>) return loaded;
    final overview = loaded.value;
    if (overview == null) {
      return const GuardedRefused(AsyncViewModel.genericFailure);
    }
    final twoFactor = overview.twoFactor.enabled;

    if (!context.mounted) return const GuardedCancelled();
    if (password != null && !twoFactor && overview.hasPassword) {
      final proof = await _provePassword(context, password);
      if (proof != null) return proof;
    }

    if (!context.mounted) return const GuardedCancelled();
    final first = await guardedWrite<T>(context, action);
    if (first is! GuardedRefused ||
        first.status != 403 ||
        first.code != ReauthGuard.requiredCode) {
      return first;
    }
    if (!twoFactor && !overview.hasPassword) {
      return const GuardedRefused(noPasswordMessage);
    }
    if (!context.mounted) return const GuardedCancelled();
    final proven = await showProofSheet(
      context,
      service: _service,
      twoFactor: twoFactor,
    );
    if (!proven || !context.mounted) return const GuardedCancelled();
    return guardedWrite<T>(context, action);
  }

  /// Écriture qui exige une preuve fraîche : avec la 2FA, la feuille de preuve
  /// s'ouvre toujours (code ou code de secours) ; sans 2FA, [password] est
  /// vérifié par le serveur. L'écriture ne part qu'une fois la preuve acceptée
  /// et n'est tentée qu'une fois.
  Future<GuardedOutcome> runFresh<T extends Object>(
    BuildContext context,
    Future<T> Function() action, {
    String? password,
  }) async {
    final loaded = await guardedWrite<SecurityOverview>(
      context,
      _service.overview,
    );
    if (loaded is! GuardedDone<SecurityOverview>) return loaded;
    final overview = loaded.value;
    if (overview == null) {
      return const GuardedRefused(AsyncViewModel.genericFailure);
    }
    if (!context.mounted) return const GuardedCancelled();
    if (overview.twoFactor.enabled) {
      final proven = await showProofSheet(
        context,
        service: _service,
        twoFactor: true,
      );
      if (!proven) return const GuardedCancelled();
    } else {
      if (!overview.hasPassword) {
        return const GuardedRefused(noPasswordMessage);
      }
      if (password == null || password.isEmpty) {
        return const GuardedRefused(securityChanged);
      }
      final proof = await _provePassword(context, password);
      if (proof != null) return proof;
    }
    if (!context.mounted) return const GuardedCancelled();
    return guardedWrite<T>(context, action);
  }

  /// Écriture qui demande un code de l'application d'authentification déjà
  /// saisi dans le formulaire : le code est prouvé d'abord (un code refusé
  /// n'écrit rien, même avec une preuve récente du serveur), puis l'écriture
  /// part une seule fois.
  Future<GuardedOutcome> runWithCode<T extends Object>(
    BuildContext context,
    Future<T> Function() action, {
    required String code,
  }) async {
    final proof = await guardedWrite<bool>(context, () async {
      await _service.prove(ReauthMethod.code, code);
      return true;
    });
    if (proof is GuardedRefused) {
      if (proof.code != wrongPasswordCode) return proof;
      return GuardedRefused(
        codeRejected,
        status: proof.status,
        code: proof.code,
        fieldErrors: const {
          codeKey: [codeRejected],
        },
      );
    }
    if (!context.mounted) return const GuardedCancelled();
    return guardedWrite<T>(context, action);
  }

  Future<GuardedRefused?> _provePassword(
    BuildContext context,
    String password,
  ) async {
    final proof = await guardedWrite<bool>(context, () async {
      await _service.prove(ReauthMethod.password, password);
      return true;
    });
    if (proof is! GuardedRefused) return null;
    if (proof.code != wrongPasswordCode) return proof;
    return GuardedRefused(
      wrongPassword,
      status: proof.status,
      code: proof.code,
      fieldErrors: const {
        passwordKey: [wrongPassword],
      },
    );
  }
}
