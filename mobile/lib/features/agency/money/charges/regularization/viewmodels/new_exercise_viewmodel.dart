import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../models/exercise_input.dart';
import '../services/exercises_service.dart';
import 'guarded_writes.dart';

class NewExerciseViewModel(
  final ExercisesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<void>
    with IdempotentWrites<void>, GuardedWrites<void> {
  String? _createdId;

  String? get createdId => _createdId;

  @override
  Future<void> fetch() async {}

  Future<WriteResult> create(NewExerciseInput input) => guardedWrite(
    'create|${input.propertyId}|${input.periodStart}|${input.periodEnd}',
    (key) async {
      final created = await _service.create(
        organization,
        input,
        idempotencyKey: key,
      );
      _createdId = created.exercise.id;
    },
  );
}
