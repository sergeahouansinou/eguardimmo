import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/supplier_contract.dart';
import '../services/contracts_service.dart';

class ContractDetailViewModel(
  final ContractsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<SupplierContract>
    with IdempotentWrites<SupplierContract> {
  bool _deleted = false;

  bool get deleted => _deleted;

  @override
  Future<SupplierContract> fetch() => _service.detail(organization, id);

  Future<WriteResult> activate() =>
      _transition('activate', () => _service.activate(organization, id));

  Future<WriteResult> terminate() =>
      _transition('terminate', () => _service.terminate(organization, id));

  Future<WriteResult> delete() async {
    final result = await write('delete:$id', (_) async {
      await _service.delete(organization, id);
    });
    if (result is WriteDone) {
      _deleted = true;
      notifySafely();
    }
    if (result is WriteRefused && result.status == 409) await load();
    return result;
  }

  Future<WriteResult> _transition(
    String action,
    Future<SupplierContract> Function() send,
  ) async {
    final contract = state.dataOrNull;
    if (contract == null) return const WriteIgnored();
    final result = await write('$action:$id:${contract.lockVersion}', (
      _,
    ) async {
      replaceData(await send());
    });
    if (result is WriteRefused && result.status == 409) await load();
    return result;
  }
}
