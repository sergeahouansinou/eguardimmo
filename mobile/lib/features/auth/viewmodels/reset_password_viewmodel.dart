import '../../../core/services/api_exception.dart';
import '../services/auth_service.dart';
import 'auth_action_viewmodel.dart';

enum ResetStage() {
  checking,
  form,
  expired,
  done,
}

class ResetPasswordViewModel(
  final AuthService _auth, {
  required final String email,
  required final String token,
}) extends AuthActionViewModel {
  ResetStage _stage = ResetStage.checking;

  ResetStage get stage => _stage;

  Future<void> check() async {
    try {
      final valid = await _auth.isPasswordResetLinkValid(
        email: email,
        token: token,
      );
      _stage = valid ? ResetStage.form : ResetStage.expired;
    } on ApiException catch (failure) {
      _stage = failure.isValidation ? ResetStage.expired : ResetStage.form;
      if (_stage == ResetStage.form) fail(failure.message);
    } on Exception {
      _stage = ResetStage.form;
      fail(AuthActionViewModel.genericFailure);
    }
    notify();
  }

  Future<bool> submit(String password) async {
    final done = await run(
      () => _auth.confirmPasswordReset(
        email: email,
        token: token,
        password: password,
      ),
    );
    if (done) {
      _stage = ResetStage.done;
      notify();
    }
    return done;
  }
}
