import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/api_error_text.dart';
import '../models/notification_preferences.dart';
import '../services/notifications_service.dart';

class PreferencesViewModel(final NotificationsService _service, {super.logger})
    extends AsyncViewModel<NotificationPreferences> {
  final _saving = <String>{};
  String? _failure;

  String? get failure => _failure;

  bool isSaving(String type, NotificationChannel channel) =>
      _saving.contains('$type|${channel.wire}');

  @override
  Future<NotificationPreferences> fetch() => _service.preferences();

  /// Bascule optimiste : la valeur affichée revient en arrière si le
  /// serveur refuse, avec son message.
  Future<void> toggle(
    TypePreference preference,
    NotificationChannel channel,
    bool enabled,
  ) async {
    final before = state.dataOrNull;
    if (before == null) return;
    final key = '${preference.type}|${channel.wire}';
    if (!_saving.add(key)) return;
    _failure = null;
    replaceData(_apply(before, preference.type, channel, enabled));
    try {
      replaceData(
        await _service.savePreferences(
          type: preference.type,
          channel: channel,
          enabled: enabled,
        ),
      );
    } on ApiException catch (error) {
      replaceData(before);
      _failure = ApiErrorText.of(error);
    } finally {
      _saving.remove(key);
      notifySafely();
    }
  }

  NotificationPreferences _apply(
    NotificationPreferences all,
    String type,
    NotificationChannel channel,
    bool enabled,
  ) => NotificationPreferences([
    for (final candidate in all.types)
      candidate.type == type
          ? candidate.withChannel(channel, enabled)
          : candidate,
  ]);
}
