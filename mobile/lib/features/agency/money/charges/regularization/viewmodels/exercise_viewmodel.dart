import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../common/models/charges_choices.dart';
import '../models/exercise.dart';
import '../models/exercise_view.dart';
import '../services/exercises_service.dart';
import '../services/keys_service.dart';
import '../services/statements_service.dart';
import 'guarded_writes.dart';

class ExerciseViewModel(
  final ExercisesService _service,
  final StatementsService _statements,
  final KeysService _keys,
  final Future<List<UnitChoice>> Function(String propertyId) _unitsOf,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<ExerciseView>
    with IdempotentWrites<ExerciseView>, GuardedWrites<ExerciseView> {
  static const prescriptionCode = 'charges_prescription_ack_required';

  List<ExcludedLease> _excluded = const [];
  bool _acknowledgementRequired = false;

  bool get acknowledgementRequired => _acknowledgementRequired;

  @override
  Future<ExerciseView> fetch() async {
    final detail = await _service.show(organization, id);
    final propertyId = detail.exercise.propertyId;
    final keys = _keys.list(organization, propertyId);
    final units = _unitsOf(propertyId);
    await Future.wait<Object?>([keys, units]);
    return ExerciseView(
      detail: detail.withExcluded(_excluded),
      keys: await keys,
      units: await units,
    );
  }

  Future<WriteResult> compute() async {
    final result = await guardedWrite('compute|$id', (key) async {
      final computed = await _service.compute(
        organization,
        id,
        idempotencyKey: key,
      );
      _excluded = computed.excluded;
    });
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> issue({bool acknowledge = false}) async {
    final result = await guardedWrite('issue|$id|$acknowledge', (key) async {
      try {
        await _service.issue(
          organization,
          id,
          acknowledgePrescription: acknowledge,
          idempotencyKey: key,
        );
      } on ApiException catch (error) {
        if (error.code == prescriptionCode) {
          _acknowledgementRequired = true;
          notifySafely();
        }
        rethrow;
      }
    });
    if (result is WriteDone) {
      _acknowledgementRequired = false;
      await load();
    }
    return result;
  }

  Future<WriteResult> discard() async {
    final result = await guardedWrite(
      'discard|$id',
      (key) => _service.discard(organization, id, idempotencyKey: key),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> retryStatement(String statementId) async {
    final result = await guardedWrite(
      'retry|$statementId',
      (key) =>
          _statements.retry(organization, statementId, idempotencyKey: key),
    );
    if (result is WriteDone) await load();
    return result;
  }
}
