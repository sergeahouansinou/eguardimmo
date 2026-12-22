import '../../../core/services/api_client.dart';
import '../../../core/utils/cursor_pages.dart';
import '../models/visit_request.dart';

class const VisitHistoryService(final ApiClient _api) {
  Future<List<VisitRequest>> list() => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '/marketplace/visit-requests',
        query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
      ),
      '/marketplace/visit-requests',
      VisitRequest.fromJson,
    ),
  );
}
