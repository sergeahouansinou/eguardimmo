import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/utils/api_error_text.dart';
import '../../viewmodels/guarded_writes.dart';
import '../models/lead.dart';
import '../services/leads_service.dart';

class const LeadsList({
  required final List<Lead> items,
  required final String? nextCursor,
}) {
  bool get hasMore => nextCursor != null;
}

class LeadsViewModel(
  final LeadsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<LeadsList> with GuardedWrites {
  LeadFilter _filter = LeadFilter.all;
  bool _loadingMore = false;
  String? _moreFailure;
  int _epoch = 0;

  LeadFilter get filter => _filter;
  bool get loadingMore => _loadingMore;
  String? get moreFailure => _moreFailure;

  @override
  String messageFor(ApiException error) =>
      error.isNotFound && error.code == null
      ? 'Les demandes de visite ne sont pas encore disponibles sur ce '
            'serveur. Réessayez plus tard.'
      : error.message;

  @override
  Future<LeadsList> fetch() async {
    _epoch++;
    _moreFailure = null;
    final page = await _service.page(organization, status: _filter.status);
    return LeadsList(items: page.items, nextCursor: page.nextCursor);
  }

  Future<void> select(LeadFilter filter) {
    if (filter == _filter) return Future.value();
    _filter = filter;
    return load(keepPrevious: false);
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || _loadingMore) return;
    final epoch = _epoch;
    _loadingMore = true;
    _moreFailure = null;
    notifySafely();
    try {
      final page = await _service.page(
        organization,
        status: _filter.status,
        cursor: cursor,
      );
      if (epoch != _epoch) return;
      final known = {for (final lead in current.items) lead.id};
      replaceData(
        LeadsList(
          items: [
            ...current.items,
            for (final lead in page.items)
              if (!known.contains(lead.id)) lead,
          ],
          nextCursor: page.nextCursor,
        ),
      );
    } on ApiException catch (error) {
      if (epoch == _epoch) _moreFailure = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Page de demandes illisible', error: error, stack: stack);
      if (epoch == _epoch) _moreFailure = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }

  Future<SaveResult<Lead>> answer(Lead lead, {String? eventId}) async {
    final result = await guarded(
      () => _service.answer(organization, lead.id, eventId: eventId),
    );
    final current = state.dataOrNull;
    if (result is Saved<Lead> && current != null) {
      final updated = result.value;
      replaceData(
        LeadsList(
          items: [
            for (final item in current.items)
              if (item.id != updated.id)
                item
              else if (_filter.status != LeadStatus.fresh)
                updated,
          ],
          nextCursor: current.nextCursor,
        ),
      );
    }
    return result;
  }
}
