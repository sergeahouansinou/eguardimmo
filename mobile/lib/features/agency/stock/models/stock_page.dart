import '../../../../core/utils/json_reader.dart';

class const StockPage<T>({
  required final List<T> items,
  required final int page,
  required final int lastPage,
  required final int total,
}) {
  bool get hasMore => page < lastPage;

  static StockPage<T> parse<T>(
    Object? body,
    String where,
    T Function(Map<String, Object?> entry) read,
  ) {
    final root = Json.object(body, where);
    final meta = Json.child(root, 'meta');
    return StockPage(
      items: [
        for (final entry in Json.dataList(root, where))
          read(Json.object(entry, where)),
      ],
      page: Json.integer(meta, 'page'),
      lastPage: Json.integer(meta, 'last_page'),
      total: Json.integer(meta, 'total'),
    );
  }
}
