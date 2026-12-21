import '../services/auth_service.dart';
import 'auth_action_viewmodel.dart';

class ForgotPasswordViewModel(final AuthService _auth)
    extends AuthActionViewModel {
  String? _sentTo;

  String? get sentTo => _sentTo;

  Future<bool> submit(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    final done = await run(() => _auth.requestPasswordReset(cleanEmail));
    if (done) _sentTo = cleanEmail;
    return done;
  }
}
