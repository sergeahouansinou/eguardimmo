import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../widgets/regularization_text.dart';

/// Écriture qui remplace le refus « double authentification requise » du
/// serveur par un message qui dit quoi faire.
mixin GuardedWrites<T> on AsyncViewModel<T>, IdempotentWrites<T> {
  Future<WriteResult> guardedWrite(
    String fingerprint,
    Future<void> Function(String key) send,
  ) => write(fingerprint, (key) async {
    try {
      await send(key);
    } on ApiException catch (error) {
      if (error.code != RegularizationText.twoFactorCode) rethrow;
      throw ApiException(
        statusCode: error.statusCode,
        message: RegularizationText.twoFactorMessage,
        code: error.code,
      );
    }
  });
}
