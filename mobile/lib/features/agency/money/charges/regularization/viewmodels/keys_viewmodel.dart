import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../models/charge_key.dart';
import '../services/keys_service.dart';
import 'guarded_writes.dart';

class KeysViewModel(
  final KeysService _service,
  final Future<List<UnitChoice>> Function(String propertyId) _unitsOf,
  final String organization,
  final String propertyId, {
  super.logger,
}) extends AsyncViewModel<List<ChargeKey>>
    with IdempotentWrites<List<ChargeKey>>, GuardedWrites<List<ChargeKey>> {
  List<UnitChoice> _units = const [];

  List<UnitChoice> get units => _units;

  @override
  Future<List<ChargeKey>> fetch() async {
    final keys = _service.list(organization, propertyId);
    final units = _unitsOf(propertyId);
    await Future.wait<Object?>([keys, units]);
    _units = await units;
    return keys;
  }

  Future<WriteResult> create({
    required String label,
    required KeyKind kind,
    required String validFrom,
    required List<KeyShareInput> shares,
  }) async {
    final result = await guardedWrite(
      'create|$label|${kind.key}|$validFrom|${_sig(shares)}',
      (key) => _service.create(
        organization,
        propertyId,
        label: label,
        kind: kind,
        validFrom: validFrom,
        shares: shares,
        idempotencyKey: key,
      ),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> addVersion(
    ChargeKey chargeKey, {
    required String validFrom,
    required List<KeyShareInput> shares,
  }) async {
    final result = await guardedWrite(
      'version|${chargeKey.id}|$validFrom|${_sig(shares)}',
      (key) => _service.addVersion(
        organization,
        propertyId,
        chargeKey.id,
        validFrom: validFrom,
        shares: shares,
        idempotencyKey: key,
      ),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> archive(ChargeKey chargeKey) async {
    final result = await guardedWrite(
      'archive|${chargeKey.id}',
      (key) => _service.archive(
        organization,
        propertyId,
        chargeKey.id,
        idempotencyKey: key,
      ),
    );
    if (result is WriteDone) await load();
    return result;
  }

  static String _sig(List<KeyShareInput> shares) =>
      shares.map((s) => '${s.unitId}:${s.weight}').join(',');
}
