import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/state/idempotent_writes.dart';
import '../../../core/utils/api_error_text.dart';
import '../models/notification_preferences.dart';
import '../services/notifications_service.dart';

/// Réglages par groupe et par canal. Les bascules restent locales jusqu'à
/// « Enregistrer » ; l'enregistrement envoie en une requête tous les types
/// modifiés (tout ou rien côté serveur).
class PreferencesViewModel(final NotificationsService _service, {super.logger})
    extends AsyncViewModel<NotificationPreferences> {
  final _pending = <String, PreferenceChange>{};
  bool _saving = false;
  String? _failure;

  bool get dirty => _pending.isNotEmpty;
  bool get saving => _saving;
  String? get failure => _failure;

  List<PreferenceGroup> get groups => state.dataOrNull?.groups ?? const [];

  @override
  Future<NotificationPreferences> fetch() => _service.preferences();

  static String _key(String type, NotificationChannel channel) =>
      '$type|${channel.wire}';

  bool isLocked(PreferenceGroup group, NotificationChannel channel) {
    final settings = group.settings(channel);
    return settings.isEmpty || settings.every((setting) => setting.locked);
  }

  bool isOn(PreferenceGroup group, NotificationChannel channel) {
    var any = false;
    for (final type in group.types) {
      final setting = type.setting(channel);
      if (setting == null) continue;
      any = true;
      final enabled = _pending[_key(type.type, channel)]?.enabled;
      if (!(enabled ?? setting.enabled)) return false;
    }
    return any;
  }

  void toggle(PreferenceGroup group, NotificationChannel channel) {
    if (_saving || isLocked(group, channel)) return;
    final target = !isOn(group, channel);
    for (final type in group.types) {
      final setting = type.setting(channel);
      if (setting == null || setting.locked) continue;
      final key = _key(type.type, channel);
      if (setting.enabled == target) {
        _pending.remove(key);
      } else {
        _pending[key] = PreferenceChange(
          type: type.type,
          channel: channel,
          enabled: target,
        );
      }
    }
    _failure = null;
    notifySafely();
  }

  Future<WriteResult> save() async {
    if (_saving || _pending.isEmpty) return const WriteIgnored();
    _saving = true;
    _failure = null;
    notifySafely();
    try {
      final saved = await _service.savePreferences(_pending.values.toList());
      _pending.clear();
      replaceData(saved);
      return const WriteDone();
    } on ApiException catch (error) {
      _failure = ApiErrorText.of(error);
      return WriteRefused(_failure!, status: error.statusCode);
    } finally {
      _saving = false;
      notifySafely();
    }
  }
}
