import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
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
  bool _loadingMore = false;
  int _generation = 0;
  String? _loadMoreError;

  bool get archived => _archived;
  bool get loadingMore => _loadingMore;
  String? get loadMoreError => _loadMoreError;
  bool get hasMore => state.dataOrNull?.hasMore ?? false;
  List<LibraryDocument> get items => state.dataOrNull?.items ?? const [];

  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<ListPage<LibraryDocument>> fetch() {
    _generation++;
    _loadMoreError = null;
    return _service.library(
      organization,
      archived: _archived,
      subject: subject,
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
    _loadingMore = true;
    _loadMoreError = null;
    notifySafely();
    final generation = _generation;
    try {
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
