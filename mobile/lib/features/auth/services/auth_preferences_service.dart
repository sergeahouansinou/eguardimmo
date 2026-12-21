import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_country.dart';
import '../models/auth_language.dart';

class const AuthPreferences({
  required final AuthCountry country,
  required final AuthLanguage language,
}) {}

class AuthPreferencesService() {
  static const _countryKey = 'auth.country';
  static const _languageKey = 'auth.language';

  Future<AuthPreferences> read() async {
    final store = await SharedPreferences.getInstance();
    return AuthPreferences(
      country: AuthCountries.byCode(store.getString(_countryKey)),
      language: AuthLanguage.fromCode(store.getString(_languageKey)),
    );
  }

  Future<void> saveCountry(AuthCountry country) async {
    final store = await SharedPreferences.getInstance();
    await store.setString(_countryKey, country.code);
  }

  Future<void> saveLanguage(AuthLanguage language) async {
    final store = await SharedPreferences.getInstance();
    await store.setString(_languageKey, language.code);
  }
}
