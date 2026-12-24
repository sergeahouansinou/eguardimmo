import '../../../core/utils/cursor_pages.dart';
import '../../../core/utils/json_reader.dart';

class const VideoComment({
  required final String id,
  required final String authorName,
  required final String initials,
  required final String text,
  required final DateTime createdAt,
  required final String? parentId,
  required final bool mine,
}) {
  factory VideoComment.fromJson(Map<String, Object?> json) {
    final author = Json.child(json, 'author');
    return VideoComment(
      id: _identifier(json, 'id'),
      authorName: Json.string(author, 'name'),
      initials: Json.string(author, 'initials'),
      text: Json.string(json, 'text'),
      createdAt: Json.date(json, 'created_at'),
      parentId: json['parent_id'] == null
          ? null
          : _identifier(json, 'parent_id'),
      mine: Json.boolean(json, 'mine'),
    );
  }

  static String _identifier(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    if (value is int) return '$value';
    throw FormatException('« $key » : identifiant attendu');
  }
}

/// Page de commentaires : `total` compte tous les commentaires de la vidéo,
/// pas seulement ceux déjà chargés.
class const CommentsPage({
  required final List<VideoComment> items,
  required final String? nextCursor,
  required final int total,
}) {
  factory CommentsPage.fromBody(Object? body) {
    final page = CursorPages.parse(
      body,
      '/marketplace/videos/comments',
      VideoComment.fromJson,
    );
    return CommentsPage(
      items: page.items,
      nextCursor: page.nextCursor,
      total: Json.integer(Json.object(body, 'commentaires'), 'total'),
    );
  }

  bool get hasMore => nextCursor != null;

  CommentsPage copyWith({
    List<VideoComment>? items,
    String? nextCursor,
    bool clearCursor = false,
    int? total,
  }) => CommentsPage(
    items: items ?? this.items,
    nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
    total: total ?? this.total,
  );
}
