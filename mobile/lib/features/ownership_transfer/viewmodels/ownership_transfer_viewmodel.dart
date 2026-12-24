import 'dart:async';

import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/api_error_text.dart';
import '../models/ownership_transfer.dart';
import '../services/ownership_transfer_service.dart';

/// `transfer` est nul quand aucun transfert ne concerne le compte : l'absence
/// est un état, pas une panne.
class const TransferData({final OwnershipTransfer? transfer}) {}

typedef TransferAction = ({bool done, String? error});

/// Maquette 35 : « Transfert de propriété ». Avec [id], charge ce transfert ;
/// sans id (lien sans identifiant), charge celui qui attend la réponse du
/// compte, à défaut le plus récent.
class OwnershipTransferViewModel(
  final OwnershipTransferService _service, {
  final String? id,
  super.logger,
}) extends AsyncViewModel<TransferData> {
  static const wrongPassword = 'Mot de passe incorrect.';
  static const missingPassword = 'Champ requis.';

  @override
  Future<TransferData> fetch() async {
    final wanted = id;
    if (wanted != null) {
      return TransferData(transfer: await _service.show(wanted));
    }
    final all = await _service.list();
    final waiting = all.where((item) => item.canRespond);
    return TransferData(
      transfer: waiting.isNotEmpty ? waiting.first : all.firstOrNull,
    );
  }

  OwnershipTransfer? get _current => state.dataOrNull?.transfer;

  Future<TransferAction> accept(String password) {
    if (password.isEmpty) {
      return Future.value((done: false, error: missingPassword));
    }
    return _act((transfer) => _service.accept(transfer.id, password));
  }

  Future<TransferAction> refuse(String reason) =>
      _act((transfer) => _service.refuse(transfer.id, reason: reason));

  Future<TransferAction> _act(
    Future<OwnershipTransfer> Function(OwnershipTransfer transfer) call,
  ) async {
    final transfer = _current;
    if (transfer == null) {
      return (done: false, error: AsyncViewModel.genericFailure);
    }
    try {
      replaceData(TransferData(transfer: await call(transfer)));
      return (done: true, error: null);
    } on ApiException catch (error) {
      if (error.isConflict) unawaited(load());
      return (done: false, error: _message(error));
    } on Exception catch (error, stack) {
      logger.error(
        'Réponse au transfert impossible',
        error: error,
        stack: stack,
      );
      return (done: false, error: AsyncViewModel.genericFailure);
    }
  }

  String _message(ApiException error) =>
      error.code == OwnershipTransferService.passwordInvalidCode
      ? wrongPassword
      : ApiErrorText.of(error);
}
