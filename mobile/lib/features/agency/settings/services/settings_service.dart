import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/settings_bundle.dart';
import '../models/settings_section.dart';

class const SettingsService(final ApiClient _api) {
  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/settings';

  Future<SettingsBundle> load(String organization) async =>
      SettingsBundle.fromEntries(_entries(await _api.get(_base(organization))));

  /// Remplace toute la section ; le serveur renvoie la section enregistrée.
  Future<SettingsEntry> save(
    String organization,
    SettingsSection section,
    Map<String, Object?> values,
  ) async => SettingsEntry.fromJson(
    Json.data(
      await _api.put('${_base(organization)}/${section.wire}', body: values),
      'paramètres',
    ),
  );

  /// Remet les six sections aux valeurs par défaut du serveur.
  Future<SettingsBundle> resetAll(String organization) async =>
      SettingsBundle.fromEntries(
        _entries(await _api.delete(_base(organization))),
      );

  static List<SettingsEntry> _entries(Object? body) => [
    for (final entry in Json.dataList(body, 'paramètres'))
      SettingsEntry.fromJson(Json.object(entry, 'section')),
  ];
}
