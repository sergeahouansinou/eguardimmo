import '../../../../core/utils/json_reader.dart';

class const Listing<T>({
  required final List<T> items,
  final bool truncated = false,
}) {}

abstract final class PagedReader() {
  static const pageSize = 100;
  static const maxPages = 40;

  static Future<Listing<T>> readAll<T>(
    Future<Object?> Function(String? cursor) fetch,
    String where,
    T Function(Map<String, Object?> entry) read,
  ) async {
    final items = <T>[];
    String? cursor;
    for (var page = 0; page < maxPages; page++) {
      final body = Json.object(await fetch(cursor), where);
      for (final entry in Json.dataList(body, where)) {
        items.add(read(Json.object(entry, where)));
      }
      cursor = Json.stringOrNull(Json.child(body, 'meta'), 'next_cursor');
      if (cursor == null) return Listing(items: items);
    }
    return Listing(items: items, truncated: true);
  }
}
