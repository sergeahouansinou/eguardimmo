import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/maintenance_plan.dart';
import '../services/maintenance_plans_service.dart';

class PlanDetailViewModel(
  final MaintenancePlansService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<MaintenancePlan>
    with IdempotentWrites<MaintenancePlan> {
  bool _deleted = false;

  bool get deleted => _deleted;

  @override
  Future<MaintenancePlan> fetch() => _service.detail(organization, id);

  Future<WriteResult> toggle() async {
    final plan = state.dataOrNull;
    if (plan == null) return const WriteIgnored();
    final activate = !plan.isActive;
    return write('toggle:$id:$activate:${plan.lockVersion}', (_) async {
      replaceData(
        activate
            ? await _service.activate(organization, id)
            : await _service.deactivate(organization, id),
      );
    });
  }

  Future<WriteResult> delete() async {
    final result = await write('delete:$id', (_) async {
      await _service.delete(organization, id);
    });
    if (result is WriteDone) {
      _deleted = true;
      notifySafely();
    }
    return result;
  }
}
