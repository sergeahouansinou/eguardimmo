import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../models/exercise_input.dart';
import '../models/statement.dart';
import '../services/statements_service.dart';
import 'guarded_writes.dart';

class StatementViewModel(
  final StatementsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<Statement>
    with IdempotentWrites<Statement>, GuardedWrites<Statement> {
  String? _rectificationId;

  String? get rectificationId => _rectificationId;

  @override
  Future<Statement> fetch() => _service.show(organization, id);

  String get pdfPath => _service.pdfPath(organization, id);

  Future<WriteResult> retry() async {
    final result = await guardedWrite(
      'retry|$id',
      (key) => _service.retry(organization, id, idempotencyKey: key),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> recordPlan(PlanInput plan) async {
    final result = await guardedWrite(
      'plan|$id|${plan.basis.key}|${plan.reason}',
      (key) => _service.recordPlan(organization, id, plan, idempotencyKey: key),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> rectify(String reason) async {
    final result = await guardedWrite('rectify|$id|$reason', (key) async {
      final exercise = await _service.rectify(
        organization,
        id,
        reason,
        idempotencyKey: key,
      );
      _rectificationId = exercise.exercise.id;
    });
    return result;
  }

  Future<WriteResult> shareFile(String fileId, {required bool visible}) async {
    final result = await guardedWrite(
      'share|$fileId|$visible',
      (key) => _service.shareFile(
        organization,
        id,
        fileId,
        visible: visible,
        idempotencyKey: key,
      ),
    );
    if (result is WriteDone) await load();
    return result;
  }
}
