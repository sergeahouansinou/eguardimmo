import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/ownership_transfer.dart';

class const OwnershipTransferService(final ApiClient _api) {
  static const passwordInvalidCode = 'ownership_transfer_password_invalid';
  static const _path = '/me/ownership-transfers';

  /// Transferts en attente et ceux traités depuis 30 jours, le plus récent
  /// en premier.
  Future<List<OwnershipTransfer>> list() async {
    final body = await _api.get(_path);
    return [
      for (final item in Json.dataList(body, 'transferts de propriété'))
        OwnershipTransfer.fromJson(Json.object(item, 'transfert de propriété')),
    ];
  }

  Future<OwnershipTransfer> show(String id) async =>
      _read(await _api.get('$_path/${PathIds.uuid(id)}'));

  Future<OwnershipTransfer> accept(String id, String password) async => _read(
    await _api.post(
      '$_path/${PathIds.uuid(id)}/acceptance',
      body: {'password': password},
    ),
  );

  Future<OwnershipTransfer> refuse(String id, {String? reason}) async {
    final text = reason?.trim() ?? '';
    return _read(
      await _api.post(
        '$_path/${PathIds.uuid(id)}/refusal',
        body: {if (text.isNotEmpty) 'reason': text},
      ),
    );
  }

  OwnershipTransfer _read(Object? body) =>
      OwnershipTransfer.fromJson(Json.data(body, 'transfert de propriété'));
}
