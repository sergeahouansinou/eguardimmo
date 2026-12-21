import '../../../../core/state/async_view_model.dart';
import '../models/activity_entry.dart';
import '../services/activity_service.dart';

class ActivityDetailViewModel(
  final ActivityService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<ActivityDetail> {
  @override
  Future<ActivityDetail> fetch() => _service.detail(organization, id);
}
