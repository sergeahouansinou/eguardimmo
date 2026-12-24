import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/listing_video.dart';
import '../models/video_comment.dart';

/// `/api/v1/marketplace/videos` : flux public (jeton facultatif : `liked`,
/// `saved` et `mine` n'existent que connecté) et actions du compte.
class const VideosService(final ApiClient _api) {
  static const pageSize = 10;
  static const commentsPageSize = 20;

  static String _video(String ref) =>
      '/marketplace/videos/${PathIds.segment(ref)}';

  Future<VideoFeed> videos({String? after}) async => VideoFeed.fromBody(
    await _api.get(
      '/marketplace/videos',
      query: {'per_page': pageSize, 'after': ?after},
    ),
  );

  Future<CommentsPage> comments(String ref, {String? after}) async =>
      CommentsPage.fromBody(
        await _api.get(
          '${_video(ref)}/comments',
          query: {'per_page': commentsPageSize, 'after': ?after},
        ),
      );

  Future<void> like(String ref) => _api.put('${_video(ref)}/like');

  Future<void> unlike(String ref) => _api.delete('${_video(ref)}/like');

  Future<void> save(String ref) => _api.put('${_video(ref)}/save');

  Future<void> unsave(String ref) => _api.delete('${_video(ref)}/save');

  Future<VideoShare> share(String ref) async => VideoShare.fromJson(
    Json.data(await _api.post('${_video(ref)}/share'), 'partage'),
  );

  Future<VideoComment> addComment(
    String ref, {
    required String text,
    String? parentId,
  }) async => VideoComment.fromJson(
    Json.data(
      await _api.post(
        '${_video(ref)}/comments',
        body: {'text': text, 'parent_id': ?parentId},
      ),
      'commentaire',
    ),
  );

  Future<void> deleteComment(String ref, String id) =>
      _api.delete('${_video(ref)}/comments/${PathIds.segment(id)}');

  Future<void> report(String ref, VideoReportReason reason) async {
    await _api.post('${_video(ref)}/reports', body: {'reason': reason.wire});
  }

  Future<void> delete(String ref) => _api.delete(_video(ref));
}
