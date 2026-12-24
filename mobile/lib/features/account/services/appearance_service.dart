import 'package:shared_preferences/shared_preferences.dart';

import '../models/appearance_mode.dart';

class AppearanceService() {
  static const _key = 'appearance.mode';

  Future<AppearanceMode> read() async {
    final store = await SharedPreferences.getInstance();
    return AppearanceMode.fromCode(store.getString(_key));
  }

  Future<void> save(AppearanceMode mode) async {
    final store = await SharedPreferences.getInstance();
    await store.setString(_key, mode.code);
  }
}
