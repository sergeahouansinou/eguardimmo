import '../../../../../../core/services/api_client.dart';
import '../../../../../../core/utils/cursor_pages.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../../../../../core/utils/path_ids.dart';
import '../../common/models/charges_enums.dart';
import '../models/exercise.dart';
import '../models/exercise_input.dart';
import '../models/source_expense.dart';

class const ExercisesService(final ApiClient _api) {
  static const csvTypes = {'text/csv'};

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/charges';

  String _one(String organization, String id) =>
      '${_base(organization)}/exercises/${PathIds.uuid(id)}';

  Future<List<Exercise>> list(
    String organization, {
    String? propertyId,
    ExerciseStatus? status,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_base(organization)}/exercises',
        query: {
          'property_id': ?propertyId,
          'status': ?status?.key,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'exercices',
      Exercise.fromJson,
    ),
  );

  Future<ExerciseDetail> show(String organization, String id) async =>
      ExerciseDetail.fromJson(
        Json.data(await _api.get(_one(organization, id)), 'exercice'),
      );

  Future<ExerciseDetail> create(
    String organization,
    NewExerciseInput input, {
    required String idempotencyKey,
  }) async => ExerciseDetail.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/exercises',
        body: input.toJson(),
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'exercice',
    ),
  );

  Future<ExerciseDetail> update(
    String organization,
    String id, {
    required int lockVersion,
    required List<Map<String, Object?>> items,
    required String idempotencyKey,
  }) async => ExerciseDetail.fromJson(
    Json.data(
      await _api.patch(
        _one(organization, id),
        body: {'lock_version': lockVersion, 'items': items},
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'exercice',
    ),
  );

  Future<ExerciseDetail> compute(
    String organization,
    String id, {
    required String idempotencyKey,
  }) async => ExerciseDetail.fromJson(
    Json.data(
      await _api.post(
        '${_one(organization, id)}/compute',
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'exercice calculé',
    ),
  );

  Future<Exercise> discard(
    String organization,
    String id, {
    required String idempotencyKey,
  }) async => Exercise.fromJson(
    Json.data(
      await _api.post(
        '${_one(organization, id)}/discard',
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'exercice écarté',
    ),
  );

  Future<ExerciseDetail> issue(
    String organization,
    String id, {
    required bool acknowledgePrescription,
    required String idempotencyKey,
  }) async => ExerciseDetail.fromJson(
    Json.data(
      await _api.post(
        '${_one(organization, id)}/issue',
        body: {if (acknowledgePrescription) 'acknowledge_prescription': true},
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'exercice émis',
    ),
  );

  Future<DownloadedFile> statementsCsv(String organization, String id) =>
      _api.fetchFile(
        '${_one(organization, id)}/statements.csv',
        allowedContentTypes: csvTypes,
      );

  Future<List<SourceExpense>> sourceExpenses(
    String organization,
    String propertyId,
  ) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_base(organization)}/expenses',
        query: {
          'property_id': PathIds.uuid(propertyId),
          'status': ExpenseStatus.recorded.key,
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'dépenses',
      SourceExpense.fromJson,
    ),
  );
}
