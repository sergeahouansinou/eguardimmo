import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/online_payment_row.dart';

typedef OnlineRead = ({List<OnlinePaymentRow> rows, bool truncated});

class const OnlineReadService(final ApiClient _api) {
  Future<OnlineRead> payments(String organization) async {
    final rows = <OnlinePaymentRow>[];
    for (var page = 1; page <= CursorPages.maxPages; page++) {
      final body = Json.object(
        await _api.get(
          '/org/${PathIds.segment(organization)}/online-payments/overview',
          query: {'tab': 'all', 'page': page, 'per_page': CursorPages.pageSize},
        ),
        'paiements en ligne',
      );
      for (final entry in Json.dataList(body, 'paiements en ligne')) {
        rows.add(OnlinePaymentRow.fromJson(Json.object(entry, 'paiement')));
      }
      final lastPage = Json.integer(Json.child(body, 'meta'), 'last_page');
      if (page >= lastPage) return (rows: rows, truncated: false);
    }
    return (rows: rows, truncated: true);
  }
}
