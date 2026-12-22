import 'package:flutter/foundation.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../auth/models/app_user.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../services/account_service.dart';

typedef ProtectedWrite = Future<GuardedOutcome> Function(
  Future<AppUser> Function() action,
);

sealed class const ProfileSaveResult();

final class const ProfileSaved({final bool emailRequested = false})
    extends ProfileSaveResult {}

final class const ProfileSaveCancelled() extends ProfileSaveResult;

final class const ProfileSaveFailed(final String message)
    extends ProfileSaveResult;

class ProfileEditViewModel(
  final AccountService _service,
  final SessionViewModel _session,
) extends ChangeNotifier {
  String? _pendingEmail;
  bool _saving = false;
  bool _disposed = false;

  String? get pendingEmail => _pendingEmail;
  bool get saving => _saving;

  /// Le téléphone et l'e-mail passent par [protect] (preuve d'identité
  /// rejouée côté serveur) ; le nom s'enregistre sans preuve.
  Future<ProfileSaveResult> save({
    required AppUser current,
    required String name,
    required String phone,
    required String email,
    required ProtectedWrite protect,
    required ProtectedWrite plain,
  }) async {
    _saving = true;
    _notify();
    try {
      final trimmedName = name.trim();
      if (trimmedName != current.name) {
        final failed = await _apply(
          plain,
          () => _service.updateName(trimmedName),
        );
        if (failed != null) return failed;
      }
      final trimmedPhone = phone.trim();
      if (trimmedPhone != (current.phone ?? '')) {
        final failed = await _apply(
          protect,
          () =>
              _service.updatePhone(trimmedPhone.isEmpty ? null : trimmedPhone),
        );
        if (failed != null) return failed;
      }
      final trimmedEmail = email.trim();
      if (trimmedEmail.toLowerCase() != current.email.toLowerCase()) {
        final outcome = await protect(() async {
          await _service.requestEmailChange(trimmedEmail);
          return current;
        });
        switch (outcome) {
          case GuardedDone():
            _pendingEmail = trimmedEmail;
            return const ProfileSaved(emailRequested: true);
          case GuardedCancelled():
            return const ProfileSaveCancelled();
          case GuardedRefused(:final message):
            return ProfileSaveFailed(message);
        }
      }
      return const ProfileSaved();
    } finally {
      _saving = false;
      _notify();
    }
  }

  Future<ProfileSaveResult?> _apply(
    ProtectedWrite write,
    Future<AppUser> Function() action,
  ) async {
    final outcome = await write(action);
    switch (outcome) {
      case GuardedDone<AppUser>(:final value?):
        _session.replaceUser(value);
        return null;
      case GuardedDone():
        return null;
      case GuardedCancelled():
        return const ProfileSaveCancelled();
      case GuardedRefused(:final message):
        return ProfileSaveFailed(message);
    }
  }

  Future<ProfileSaveResult> cancelEmailChange({
    required AppUser current,
    required ProtectedWrite plain,
  }) async {
    final outcome = await plain(() async {
      await _service.cancelEmailChange();
      return current;
    });
    switch (outcome) {
      case GuardedDone():
        _pendingEmail = null;
        _notify();
        return const ProfileSaved();
      case GuardedCancelled():
        return const ProfileSaveCancelled();
      case GuardedRefused(:final message):
        return ProfileSaveFailed(message);
    }
  }

  Future<ProfileSaveResult> confirmEmail(
    String code,
    ProtectedWrite plain,
  ) async {
    final outcome = await plain(() => _service.confirmEmailChange(code));
    switch (outcome) {
      case GuardedDone<AppUser>(:final value?):
        _session.replaceUser(value);
        _pendingEmail = null;
        _notify();
        return const ProfileSaved();
      case GuardedDone():
        return const ProfileSaved();
      case GuardedCancelled():
        return const ProfileSaveCancelled();
      case GuardedRefused(:final message):
        return ProfileSaveFailed(message);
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
