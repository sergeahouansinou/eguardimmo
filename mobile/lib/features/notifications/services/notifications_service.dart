import '../../../core/services/api_client.dart';
import '../../../core/state/list_page.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/app_notification.dart';
import '../models/notification_preferences.dart';

class const NotificationsService(final ApiClient _api) {
  static const pageSize = 25;

  Future<ListPage<AppNotification>> list({
    bool unreadOnly = false,
    String? cursor,
  }) async {
    final root = Json.object(
      await _api.get(
        '/notifications',
        query: {
          'per_page': pageSize,
          'cursor': ?cursor,
          if (unreadOnly) 'unread': '1',
        },
      ),
      'notifications',
    );
    return ListPage(
      items: [
        for (final entry in Json.dataList(root, 'notifications'))
          AppNotification.fromJson(Json.object(entry, 'notification')),
      ],
      nextCursor: Json.stringOrNull(Json.child(root, 'meta'), 'next_cursor'),
    );
  }

  Future<int> unreadCount() async => Json.integer(
    Json.data(await _api.get('/notifications/unread-count'), 'compteur'),
    'unread',
  );

  Future<AppNotification> markRead(String id) async => AppNotification.fromJson(
    Json.data(
      await _api.post('/notifications/${PathIds.segment(id)}/read'),
      'notification',
    ),
  );

  Future<int> markAllRead() async => Json.integer(
    Json.data(await _api.post('/notifications/read-all'), 'lecture'),
    'updated',
  );

  Future<NotificationPreferences> preferences() async =>
      NotificationPreferences.fromJson(
        Json.data(await _api.get('/notifications/preferences'), 'préférences'),
      );

  Future<NotificationPreferences> savePreferences(
    List<PreferenceChange> changes,
  ) async => NotificationPreferences.fromJson(
    Json.data(
      await _api.put(
        '/notifications/preferences',
        body: {
          'preferences': [
            for (final change in changes)
              {
                'type': change.type,
                'channel': change.channel.wire,
                'enabled': change.enabled,
              },
          ],
        },
      ),
      'préférences',
    ),
  );
}
