import 'app_notification.dart';

sealed class const NotificationListItem();

final class const NotificationHeading(final String label)
    extends NotificationListItem;

final class const NotificationEntry(final AppNotification notification)
    extends NotificationListItem;

/// Regroupement par jour de la liste : Aujourd’hui, Hier, Cette semaine
/// (les six jours précédents) puis Plus ancien.
abstract final class NotificationGroups() {
  static const today = 'Aujourd’hui';
  static const yesterday = 'Hier';
  static const week = 'Cette semaine';
  static const older = 'Plus ancien';

  static List<NotificationListItem> of(
    List<AppNotification> items,
    DateTime now,
  ) {
    final today0 = _day(now);
    final rows = <NotificationListItem>[];
    String? last;
    for (final item in items) {
      final label = _label(_day(item.createdAt.toLocal()), today0);
      if (label != last) {
        rows.add(NotificationHeading(label));
        last = label;
      }
      rows.add(NotificationEntry(item));
    }
    return rows;
  }

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String _label(DateTime day, DateTime today0) {
    final age = DateTime.utc(
      today0.year,
      today0.month,
      today0.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
    if (age <= 0) return today;
    if (age == 1) return yesterday;
    if (age < 7) return week;
    return older;
  }
}
