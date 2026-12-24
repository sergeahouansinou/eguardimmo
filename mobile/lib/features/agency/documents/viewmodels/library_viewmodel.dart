import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/state/list_page.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/documents_access.dart';
import '../models/documents_overview.dart';
import '../models/library_document.dart';
import '../services/agency_documents_service.dart';

/// Liste paginée par curseur de la bibliothèque : actifs ou archivés, de toute
/// l'agence ou d'un seul rattachement (dossier).
class LibraryViewModel(
  final AgencyDocumentsService _service,
  final String organization, {
  final DocumentSubject? subject,
  super.logger,
}) extends AsyncViewModel<ListPage<LibraryDocument>> {
  bool _archived = false;
  bool _withArchived = false;
  String? _activeCursor;
  String? _archivedCursor;
  bool _loadingMore = false;
  bool _writing = false;
  int _generation = 0;
  String? _loadMoreError;

  bool get archived => _archived;
  bool get withArchived => _withArchived;
  bool get loadingMore => _loadingMore;
  bool get writing => _writing;
  String? get loadMoreError => _loadMoreError;
  bool get hasMore => state.dataOrNull?.hasMore ?? false;
  List<LibraryDocument> get items => state.dataOrNull?.items ?? const [];

  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<ListPage<LibraryDocument>> fetch() async {
    _generation++;
    _loadMoreError = null;
    if (!_withArchived) {
      return _service.library(
        organization,
        archived: _archived,
        subject: subject,
      );
    }
    final pages = await Future.wait([
      _service.library(organization, subject: subject),
      _service.library(organization, archived: true, subject: subject),
    ]);
    _activeCursor = pages[0].nextCursor;
    _archivedCursor = pages[1].nextCursor;
    return _merged([...pages[0].items, ...pages[1].items]);
  }

  /// Le serveur ne sait lister que les actifs ou que les archivés : « tous »
  /// se compose de deux listes lues côte à côte et triées par date de dépôt.
  ListPage<LibraryDocument> _merged(List<LibraryDocument> items) {
    final known = <String>{};
    final unique = [
      for (final item in items)
        if (known.add(item.id)) item,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return ListPage(
      items: unique,
      nextCursor: _activeCursor != null || _archivedCursor != null
          ? 'fusion'
          : null,
    );
  }

  Future<void> showWithArchived(bool value) async {
    if (value == _withArchived) return;
    _withArchived = value;
    await load(keepPrevious: false);
  }

  /// Archive ou restaure un document de la liste ; la liste n'affiche ensuite
  /// que l'état renvoyé par le serveur.
  Future<WriteResult> setArchived(
    LibraryDocument document, {
    required bool archived,
  }) async {
    if (_writing) return const WriteIgnored();
    _writing = true;
    notifySafely();
    try {
      final updated = archived
          ? await _service.archive(organization, document.id)
          : await _service.restore(organization, document.id);
      _apply(updated);
      return const WriteDone();
    } on ApiException catch (error) {
      return WriteRefused(
        ApiErrorText.of(error),
        status: error.statusCode,
        fieldErrors: error.fieldErrors,
      );
    } on Exception catch (error, stack) {
      logger.error('Archivage impossible', error: error, stack: stack);
      return const WriteRefused(AsyncViewModel.genericFailure);
    } finally {
      _writing = false;
      notifySafely();
    }
  }

  void _apply(LibraryDocument updated) {
    final current = state.dataOrNull;
    if (current == null) return;
    final keep = _withArchived || updated.archived == _archived;
    replaceData(
      ListPage(
        items: [
          for (final item in current.items)
            if (item.id != updated.id) item else if (keep) updated,
        ],
        nextCursor: current.nextCursor,
      ),
    );
  }

  Future<void> showArchived(bool value) async {
    if (value == _archived) return;
    _archived = value;
    await load(keepPrevious: false);
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || _loadingMore) return;
    final merged = _withArchived && !_archived;
    _loadingMore = true;
    _loadMoreError = null;
    notifySafely();
    final generation = _generation;
    try {
      if (merged) {
        final active = _activeCursor;
        final archived = _archivedCursor;
        final pages = await Future.wait([
          if (active != null)
            _service.library(organization, cursor: active, subject: subject),
          if (archived != null)
            _service.library(
              organization,
              cursor: archived,
              archived: true,
              subject: subject,
            ),
        ]);
        if (generation == _generation) {
          var index = 0;
          if (active != null) _activeCursor = pages[index++].nextCursor;
          if (archived != null) _archivedCursor = pages[index].nextCursor;
          replaceData(
            _merged([
              ...current.items,
              for (final page in pages) ...page.items,
            ]),
          );
        }
        return;
      }
      final next = await _service.library(
        organization,
        cursor: cursor,
        archived: _archived,
        subject: subject,
      );
      if (generation == _generation) {
        final known = {for (final item in current.items) item.id};
        replaceData(
          ListPage(
            items: [
              ...current.items,
              ...next.items.where((item) => !known.contains(item.id)),
            ],
            nextCursor: next.nextCursor,
          ),
        );
      }
    } on ApiException catch (error) {
      if (generation == _generation) _loadMoreError = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Page suivante illisible', error: error, stack: stack);
      if (generation == _generation) {
        _loadMoreError = AsyncViewModel.genericFailure;
      }
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }
}

class DocumentsOverviewViewModel(
  final AgencyDocumentsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<DocumentsOverview> {
  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<DocumentsOverview> fetch() => _service.overview(organization);
}

class DocumentsAccessViewModel(
  final AgencyDocumentsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<DocumentsAccess> {
  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<DocumentsAccess> fetch() => _service.access(organization);
}
