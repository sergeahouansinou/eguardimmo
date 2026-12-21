import '../services/api_client.dart';

enum ReauthMethod(final String field) {
  code('code'),
  recoveryCode('recovery_code'),
  password('password'),
}

class const ReauthService({required final ApiClient api}) {
  Future<void> prove(ReauthMethod method, String value) async {
    await api.post('/auth/reauthentication', body: {method.field: value});
  }
}
