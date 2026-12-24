import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/cleaning_draft.dart';
import '../models/housekeeping_enums.dart';
import '../models/housekeeping_room.dart';
import '../models/housekeeping_task.dart';

/// Ménage et entretiens de l'agence. Les écritures renvoient la tâche telle
/// que le serveur l'a enregistrée ; rien n'est déduit côté application.
class const HousekeepingService(final ApiClient _api) {
  Future<List<CleaningTask>> tasks(
    String organization, {
    CleaningStatus? status,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_base(organization)}/tasks',
        query: {
          'status': ?status?.key,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'tâches de ménage',
      CleaningTask.fromJson,
    ),
  );

  Future<CleaningTask?> latestTask(String organization) async {
    final page = CursorPages.parse(
      await _api.get('${_base(organization)}/tasks', query: {'per_page': 1}),
      'tâches de ménage',
      CleaningTask.fromJson,
    );
    return page.items.firstOrNull;
  }

  Future<CleaningTask> task(String organization, String id) async =>
      CleaningTask.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/tasks/${PathIds.uuid(id)}'),
          'tâche de ménage',
        ),
      );

  Future<CleaningTask> create(
    String organization,
    CleaningDraft draft, {
    required String clientId,
  }) async => CleaningTask.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/tasks',
        body: {...draft.toJson(), 'client_id': clientId},
      ),
      'tâche de ménage',
    ),
  );

  Future<CleaningTask> transition(
    String organization,
    String id,
    TaskAction action,
  ) async => CleaningTask.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/tasks/${PathIds.uuid(id)}/${action.path}',
      ),
      'tâche de ménage',
    ),
  );

  Future<CleaningTask> setItem(
    String organization,
    String taskId,
    String itemId, {
    required bool done,
  }) async => CleaningTask.fromJson(
    Json.data(
      await _api.patch(
        '${_base(organization)}/tasks/${PathIds.uuid(taskId)}'
        '/items/${PathIds.uuid(itemId)}',
        body: {'done': done},
      ),
      'tâche de ménage',
    ),
  );

  Future<int> autoAssign(String organization) async => Json.integer(
    Json.data(
      await _api.post('${_base(organization)}/tasks/auto-assign'),
      'assignation automatique',
    ),
    'assigned',
  );

  Future<List<CleaningRoom>> rooms(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_base(organization)}/rooms'),
      'chambres',
    ))
      CleaningRoom.fromJson(Json.object(entry, 'chambre')),
  ];

  Future<CleaningStats> stats(String organization, {DateTime? day}) async =>
      CleaningStats.fromJson(
        Json.data(
          await _api.get(
            '${_base(organization)}/stats',
            query: {'date': ?(day == null ? null : Formatters.isoDate(day))},
          ),
          'bilan du ménage',
        ),
      );

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/housekeeping';
}

enum TaskAction(final String path) {
  start('start'),
  complete('complete'),
  inspect('inspect'),
  reopen('reopen'),
  cancel('cancel'),
}
