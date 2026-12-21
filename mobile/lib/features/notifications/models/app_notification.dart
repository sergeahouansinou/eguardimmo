import '../../../core/utils/json_reader.dart';

enum NotificationTone(final String wire) {
  info('info'),
  success('success'),
  warning('warning'),
  danger('danger');

  static NotificationTone parse(String? wire) =>
      values.firstWhere((tone) => tone.wire == wire, orElse: () => info);
}

class const AppNotification({
  required final String id,
  required final String type,
  required final NotificationTone tone,
  required final String title,
  required final String? detail,
  required final bool unread,
  required final String? href,
  required final String? organizationId,
  required final DateTime createdAt,
  required final DateTime? readAt,
}) {
  factory AppNotification.fromJson(Map<String, Object?> json) =>
      AppNotification(
        id: Json.string(json, 'id'),
        type: Json.string(json, 'type'),
        tone: NotificationTone.parse(Json.stringOrNull(json, 'tone')),
        title: Json.string(json, 'title'),
        detail: Json.stringOrNull(json, 'detail'),
        unread: Json.boolean(json, 'unread'),
        href: Json.stringOrNull(json, 'href'),
        organizationId: Json.stringOrNull(json, 'organization_id'),
        createdAt: Json.date(json, 'created_at'),
        readAt: Json.dateOrNull(json, 'read_at'),
      );

  AppNotification asRead(DateTime now) => AppNotification(
    id: id,
    type: type,
    tone: tone,
    title: title,
    detail: detail,
    unread: false,
    href: href,
    organizationId: organizationId,
    createdAt: createdAt,
    readAt: readAt ?? now,
  );
}
