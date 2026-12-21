import '../../../../../../core/state/async_view_model.dart';
import '../../common/models/charges_enums.dart';
import '../models/exercise.dart';
import '../services/exercises_service.dart';

class ExercisesViewModel(
  final ExercisesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<Exercise>> {
  ExerciseStatus? _status;
  String? _propertyId;

  ExerciseStatus? get status => _status;
  String? get propertyId => _propertyId;

  Future<void> selectStatus(ExerciseStatus? status) {
    if (status == _status) return Future.value();
    _status = status;
    return load(keepPrevious: false);
  }

  Future<void> selectProperty(String? propertyId) {
    if (propertyId == _propertyId) return Future.value();
    _propertyId = propertyId;
    return load(keepPrevious: false);
  }

  @override
  Future<List<Exercise>> fetch() =>
      _service.list(organization, propertyId: _propertyId, status: _status);
}
