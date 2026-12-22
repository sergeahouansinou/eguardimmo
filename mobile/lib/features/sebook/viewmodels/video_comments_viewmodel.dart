import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../models/video_comment.dart';
import '../services/videos_service.dart';

/// Commentaires d'une vidéo : lecture par curseur, envoi, réponse (le texte
/// part préfixé du nom de l'auteur, comme sur la maquette) et suppression des
/// siens. [onTotal] reporte le compteur sur la vidéo du flux.
class VideoCommentsViewModel(
  final VideosService _service,
  final String ref, {
  final void Function(int total)? onTotal,
  super.logger,
}) extends AsyncViewModel<CommentsPage> {
  static const textMaxLength = 500;

  VideoComment? _replyTo;
  bool _sending = false;
  bool _loadingMore = false;
  String? _error;

  VideoComment? get replyTo => _replyTo;
  bool get sending => _sending;
  bool get loadingMore => _loadingMore;
  String? get error => _error;

  String get replyPrefix => _replyTo == null ? '' : '@${_replyTo!.authorName} ';

  int get draftLimit => textMaxLength - replyPrefix.length;

  @override
  Future<CommentsPage> fetch() => _service.comments(ref);

  void startReply(VideoComment comment) {
    _replyTo = comment;
    _error = null;
    notifySafely();
  }

  void cancelReply() {
    _replyTo = null;
    notifySafely();
  }

  Future<void> loadMore() async {
    final page = state.dataOrNull;
    if (page == null || !page.hasMore || _loadingMore) return;
    _loadingMore = true;
    _error = null;
    notifySafely();
    try {
      final next = await _service.comments(ref, after: page.nextCursor);
      final current = state.dataOrNull ?? page;
      final known = {for (final comment in current.items) comment.id};
      replaceData(
        current.copyWith(
          items: [
            ...current.items,
            for (final comment in next.items)
              if (!known.contains(comment.id)) comment,
          ],
          nextCursor: next.nextCursor,
          clearCursor: next.nextCursor == null,
          total: next.total,
        ),
      );
    } on ApiException catch (error) {
      _error = error.message;
    } on Exception catch (error, stack) {
      logger.error(
        'Commentaires suivants impossibles',
        error: error,
        stack: stack,
      );
      _error = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  /// Renvoie `true` quand le commentaire est publié ; sinon [error] explique.
  Future<bool> send(String draft) async {
    final text = draft.trim();
    final page = state.dataOrNull;
    if (text.isEmpty || _sending || page == null) return false;
    _sending = true;
    _error = null;
    notifySafely();
    try {
      final reply = _replyTo;
      final created = await _service.addComment(
        ref,
        text: '$replyPrefix$text',
        parentId: reply == null ? null : (reply.parentId ?? reply.id),
      );
      final current = state.dataOrNull ?? page;
      _replyTo = null;
      _publish(
        current.copyWith(
          items: [...current.items, created],
          total: current.total + 1,
        ),
      );
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      return false;
    } on Exception catch (error, stack) {
      logger.error('Commentaire impossible', error: error, stack: stack);
      _error = AsyncViewModel.genericFailure;
      return false;
    } finally {
      _sending = false;
      notifySafely();
    }
  }

  Future<void> remove(VideoComment comment) async {
    final page = state.dataOrNull;
    if (page == null || !comment.mine) return;
    _error = null;
    _publish(
      page.copyWith(
        items: [
          for (final item in page.items)
            if (item.id != comment.id) item,
        ],
        total: page.total - 1,
      ),
    );
    try {
      await _service.deleteComment(ref, comment.id);
    } on ApiException catch (error) {
      _restore(page, error.message);
    } on Exception catch (error, stack) {
      logger.error(
        'Suppression de commentaire impossible',
        error: error,
        stack: stack,
      );
      _restore(page, AsyncViewModel.genericFailure);
    }
  }

  void _restore(CommentsPage page, String message) {
    _error = message;
    _publish(page);
  }

  void _publish(CommentsPage page) {
    replaceData(page);
    onTotal?.call(page.total);
  }
}
