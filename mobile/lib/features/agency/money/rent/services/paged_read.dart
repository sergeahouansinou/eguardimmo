import '../../../../../core/utils/cursor_pages.dart';

typedef PagedRead<T> = ({List<T> items, bool truncated});

abstract final class PagedReads() {
  static Future<PagedRead<T>> byCursor<T>(
    Future<Object?> Function(String? cursor) fetch,
    String where,
    T Function(Map<String, Object?> entry) read,
  ) async {
    final items = <T>[];
    String? cursor;
    for (var page = 0; page < CursorPages.maxPages; page++) {
      final result = CursorPages.parse(await fetch(cursor), where, read);
      items.addAll(result.items);
      cursor = result.nextCursor;
      if (cursor == null) return (items: items, truncated: false);
    }
    return (items: items, truncated: true);
  }
}
