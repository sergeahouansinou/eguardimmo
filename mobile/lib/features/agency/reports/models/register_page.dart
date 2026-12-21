import '../../../../core/utils/json_reader.dart';

class const RegisterMeta({
  required final int page,
  required final int perPage,
  required final int total,
  required final int lastPage,
}) {
  factory RegisterMeta.fromJson(Map<String, Object?> json) => RegisterMeta(
    page: Json.integer(json, 'page'),
    perPage: Json.integer(json, 'per_page'),
    total: Json.integer(json, 'total'),
    lastPage: Json.integer(json, 'last_page'),
  );

  bool get hasMore => page < lastPage;
}

class const RegisterPage<T>({
  required final List<T> items,
  required final RegisterMeta meta,
}) {
  static RegisterPage<T> parse<T>(
    Object? body,
    String where,
    T Function(Map<String, Object?> entry) read,
  ) {
    final root = Json.object(body, where);
    return RegisterPage(
      items: [
        for (final entry in Json.dataList(root, where))
          read(Json.object(entry, where)),
      ],
      meta: RegisterMeta.fromJson(Json.child(root, 'meta')),
    );
  }
}

class const RegisterPerson({
  required final String id,
  required final String displayName,
}) {
  factory RegisterPerson.fromJson(Map<String, Object?> json) => RegisterPerson(
    id: Json.string(json, 'id'),
    displayName: Json.string(json, 'display_name'),
  );

  static RegisterPerson? fromJsonOrNull(Map<String, Object?> json, String key) {
    final child = Json.childOrNull(json, key);
    return child == null ? null : RegisterPerson.fromJson(child);
  }

  static List<RegisterPerson> list(Map<String, Object?> json, String key) => [
    for (final entry in Json.list(json[key], key))
      RegisterPerson.fromJson(Json.object(entry, key)),
  ];
}
