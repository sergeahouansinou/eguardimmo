import '../models/registration_profile.dart';
import '../services/auth_service.dart';
import 'auth_action_viewmodel.dart';

class RegisterViewModel(final AuthService _auth) extends AuthActionViewModel {
  RegistrationProfile _profile = RegistrationProfile.individualLandlord;
  String? _registeredEmail;

  RegistrationProfile get profile => _profile;
  String? get registeredEmail => _registeredEmail;

  void pick(RegistrationProfile profile) {
    if (profile == _profile) return;
    _profile = profile;
    notify();
  }

  Future<bool> submit({
    required String name,
    required String email,
    required String password,
  }) async {
    if (_profile.inviteOnly) return false;
    final cleanEmail = email.trim().toLowerCase();
    final done = await run(
      () => _auth.register(
        name: name.trim(),
        email: cleanEmail,
        password: password,
        profile: _profile,
      ),
    );
    if (done) _registeredEmail = cleanEmail;
    return done;
  }
}
