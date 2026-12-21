import '../../../../core/services/api_client.dart';
import '../../../../core/state/list_page.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/activity_entry.dart';

class const ActivityService(final ApiClient _api) {
  static const pageSize = 25;

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/activity';

  Future<ListPage<ActivityEntry>> list(
    String organization, {
    ActivityGroup group = ActivityGroup.all,
    DateTime? from,
    DateTime? to,
    String? cursor,
  }) async {
    final root = Json.object(
      await _api.get(
        _base(organization),
        query: {
          'per_page': pageSize,
          'sort': 'newest',
          'group': ?group.wire,
          if (from != null) 'from': Formatters.isoDate(from),
          if (to != null) 'to': Formatters.isoDate(to),
          'cursor': ?cursor,
        },
      ),
      'journal',
    );
    final meta = Json.child(root, 'meta');
    final next = Json.stringOrNull(meta, 'next_cursor');
    final hasMore = Json.boolean(meta, 'has_more');
    if (hasMore && next == null) {
      throw const FormatException('journal : curseur de page manquant');
    }
    return ListPage(
      items: [
        for (final entry in Json.dataList(root, 'journal'))
          ActivityEntry.fromJson(Json.object(entry, 'ligne')),
      ],
      nextCursor: hasMore ? next : null,
    );
  }

  Future<ActivityDetail> detail(String organization, String id) async =>
      ActivityDetail.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/${PathIds.uuid(id)}'),
          'détail',
        ),
      );
}
