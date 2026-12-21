import '../../../../../../core/services/api_client.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../../../../../core/utils/path_ids.dart';
import '../models/exercise.dart';
import '../models/exercise_input.dart';
import '../models/statement.dart';
import '../models/statement_overview.dart';

class const StatementsQuery({
  final int? year,
  final String tab = 'all',
  final String query = '',
  final String? propertyId,
  final String sort = 'unit',
  final bool descending = false,
  final int page = 1,
}) {
  static const perPage = 50;

  Map<String, Object?> toQuery() => {
    'year': ?year,
    'tab': tab,
    if (query.trim().isNotEmpty) 'q': query.trim(),
    'property': ?propertyId,
    'sort': sort,
    'direction': descending ? 'desc' : 'asc',
    'page': page,
    'per_page': perPage,
  };
}

class const StatementsService(final ApiClient _api) {
  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/charges/statements';

  String _one(String organization, String id) =>
      '${_base(organization)}/${PathIds.uuid(id)}';

  Future<StatementsOverview> overview(
    String organization,
    StatementsQuery query,
  ) async => StatementsOverview.fromJson(
    await _api.get('${_base(organization)}/overview', query: query.toQuery()),
  );

  Future<Statement> show(String organization, String id) async =>
      Statement.fromJson(
        Json.data(await _api.get(_one(organization, id)), 'décompte'),
      );

  String pdfPath(String organization, String id) =>
      '${_one(organization, id)}/pdf';

  Future<DownloadedFile> pdf(String organization, String id) => _api.fetchFile(
    pdfPath(organization, id),
    allowedContentTypes: ApiClient.pdfContentTypes,
  );

  Future<Statement> retry(
    String organization,
    String id, {
    required String idempotencyKey,
  }) async => Statement.fromJson(
    Json.data(
      await _api.post(
        '${_one(organization, id)}/retry',
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'décompte',
    ),
  );

  Future<ExerciseDetail> rectify(
    String organization,
    String id,
    String reason, {
    required String idempotencyKey,
  }) async => ExerciseDetail.fromJson(
    Json.data(
      await _api.post(
        '${_one(organization, id)}/rectify',
        body: {'reason': reason.trim()},
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'rectification',
    ),
  );

  Future<Statement> recordPlan(
    String organization,
    String id,
    PlanInput plan, {
    required String idempotencyKey,
  }) async => Statement.fromJson(
    Json.data(
      await _api.post(
        '${_one(organization, id)}/installment-plan',
        body: plan.toJson(),
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'décompte',
    ),
  );

  Future<Statement> shareFile(
    String organization,
    String id,
    String fileId, {
    required bool visible,
    required String idempotencyKey,
  }) async => Statement.fromJson(
    Json.data(
      await _api.patch(
        '${_one(organization, id)}/files/${PathIds.uuid(fileId)}',
        body: {'tenant_visible': visible},
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'décompte',
    ),
  );
}
