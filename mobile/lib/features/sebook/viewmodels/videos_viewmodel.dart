import 'dart:async';

import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../models/listing_video.dart';
import '../services/videos_service.dart';

typedef VideoShareOutcome = ({String? url, String? failure});

/// Flux vertical des vidéos d'annonces : lecture publique, actions du compte
/// optimistes avec retour arrière et message clair en cas d'échec.
class VideosViewModel(final VideosService _service, {super.logger})
    extends AsyncViewModel<VideoFeed> {
  static const alreadyReported = 'Vous avez déjà signalé cette vidéo.';

  final Set<String> _pending = {};
  String? _account;
  Future<void>? _reload;

  /// Le flux porte `liked`, `saved` et `mine` du compte : il est relu quand
  /// le compte change, sans effacer les vidéos affichées.
  void useAccount(String? id) {
    if (id == _account) return;
    _account = id;
    if (state.dataOrNull == null && !state.isLoading) return;
    scheduleMicrotask(() => _reload = load());
  }

  Future<void> get settled => _reload ?? Future<void>.value();

  @override
  Future<VideoFeed> fetch() => _service.videos();

  ListingVideo? find(String ref) {
    for (final video in state.dataOrNull?.items ?? const <ListingVideo>[]) {
      if (video.ref == ref) return video;
    }
    return null;
  }

  Future<String?> loadMore() async {
    final feed = state.dataOrNull;
    if (feed == null || !feed.hasMore || feed.loadingMore || state.isLoading) {
      return null;
    }
    replaceData(feed.copyWith(loadingMore: true, clearFailure: true));
    try {
      final next = await _service.videos(after: feed.nextCursor);
      final current = state.dataOrNull ?? feed;
      final known = {for (final video in current.items) video.ref};
      replaceData(
        VideoFeed(
          items: [
            ...current.items,
            for (final video in next.items)
              if (!known.contains(video.ref)) video,
          ],
          nextCursor: next.nextCursor,
        ),
      );
      return null;
    } on ApiException catch (error) {
      return _stopLoadingMore(feed, error.message);
    } on Exception catch (error, stack) {
      logger.error('Page de vidéos impossible', error: error, stack: stack);
      return _stopLoadingMore(feed, AsyncViewModel.genericFailure);
    }
  }

  String _stopLoadingMore(VideoFeed feed, String message) {
    final current = state.dataOrNull ?? feed;
    replaceData(current.copyWith(loadingMore: false, moreFailure: message));
    return message;
  }

  Future<String?> toggleLike(String ref) => _optimistic(
    'like:$ref',
    ref,
    change: (video) => video.copyWith(
      liked: !video.liked,
      likes: video.liked ? video.likes - 1 : video.likes + 1,
    ),
    restore: (current, before) =>
        current.copyWith(liked: before.liked, likes: before.likes),
    send: (before) => before.liked ? _service.unlike(ref) : _service.like(ref),
  );

  Future<String?> toggleSave(String ref) => _optimistic(
    'save:$ref',
    ref,
    change: (video) => video.copyWith(
      saved: !video.saved,
      saves: video.saved ? video.saves - 1 : video.saves + 1,
    ),
    restore: (current, before) =>
        current.copyWith(saved: before.saved, saves: before.saves),
    send: (before) => before.saved ? _service.unsave(ref) : _service.save(ref),
  );

  Future<VideoShareOutcome> share(String ref) async {
    try {
      final shared = await _service.share(ref);
      _update(
        ref,
        (video) => video.copyWith(shares: shared.shares ?? video.shares + 1),
      );
      return (url: shared.url, failure: null);
    } on ApiException catch (error) {
      return (url: null, failure: error.message);
    } on Exception catch (error, stack) {
      logger.error('Partage impossible', error: error, stack: stack);
      return (url: null, failure: AsyncViewModel.genericFailure);
    }
  }

  Future<String?> report(String ref, VideoReportReason reason) async {
    try {
      await _service.report(ref, reason);
      return null;
    } on ApiException catch (error) {
      return error.isConflict ? alreadyReported : error.message;
    } on Exception catch (error, stack) {
      logger.error('Signalement impossible', error: error, stack: stack);
      return AsyncViewModel.genericFailure;
    }
  }

  Future<String?> remove(String ref) async {
    try {
      await _service.delete(ref);
      final feed = state.dataOrNull;
      if (feed != null) {
        replaceData(
          feed.copyWith(
            items: [
              for (final video in feed.items)
                if (video.ref != ref) video,
            ],
          ),
        );
      }
      return null;
    } on ApiException catch (error) {
      return error.message;
    } on Exception catch (error, stack) {
      logger.error(
        'Suppression de vidéo impossible',
        error: error,
        stack: stack,
      );
      return AsyncViewModel.genericFailure;
    }
  }

  void setCommentCount(String ref, int total) =>
      _update(ref, (video) => video.copyWith(comments: total));

  Future<String?> _optimistic(
    String key,
    String ref, {
    required ListingVideo Function(ListingVideo video) change,
    required ListingVideo Function(ListingVideo current, ListingVideo before)
    restore,
    required Future<void> Function(ListingVideo before) send,
  }) async {
    final before = find(ref);
    if (before == null || !_pending.add(key)) return null;
    _update(ref, change);
    try {
      await send(before);
      return null;
    } on ApiException catch (error) {
      _update(ref, (current) => restore(current, before));
      return error.message;
    } on Exception catch (error, stack) {
      logger.error(
        'Action sur la vidéo impossible',
        error: error,
        stack: stack,
      );
      _update(ref, (current) => restore(current, before));
      return AsyncViewModel.genericFailure;
    } finally {
      _pending.remove(key);
    }
  }

  void _update(String ref, ListingVideo Function(ListingVideo video) change) {
    final feed = state.dataOrNull;
    if (feed == null) return;
    replaceData(
      feed.copyWith(
        items: [
          for (final video in feed.items)
            video.ref == ref ? change(video) : video,
        ],
      ),
    );
  }
}
