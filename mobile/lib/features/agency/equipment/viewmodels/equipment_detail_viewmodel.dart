import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/equipment.dart';
import '../services/equipment_service.dart';

class EquipmentDetailViewModel(
  final EquipmentService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<EquipmentDetail>
    with IdempotentWrites<EquipmentDetail> {
  @override
  Future<EquipmentDetail> fetch() => _service.detail(organization, id);

  Future<WriteResult> changeStatus(EquipmentStatus status) async {
    final lock = state.dataOrNull?.equipment.lockVersion;
    if (lock == null) return const WriteIgnored();
    final result = await write('status:$id:${status.key}:$lock', (_) async {
      replaceData(
        await _service.changeStatus(
          organization,
          id,
          status,
          lockVersion: lock,
        ),
      );
    });
    if (result is WriteRefused && result.status == 409) await load();
    return result;
  }
}
