import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../services/lease_errors.dart';

mixin LeaseWrites<T> on AsyncViewModel<T> {
  bool _busy = false;

  bool get busy => _busy;

  @protected
  Future<WriteResult> guarded(
    Future<void> Function() send, {
    bool creates = false,
  }) async {
    if (_busy) return const WriteIgnored();
    _busy = true;
    notifySafely();
    try {
      await send();
      return const WriteDone();
    } on ApiException catch (error) {
      final text = LeaseErrors.text(error);
      return WriteRefused(
        creates && LeaseErrors.isUncertain(error)
            ? '$text ${LeaseErrors.uncertainHint}'
            : text,
        status: error.statusCode,
        fieldErrors: error.fieldErrors,
      );
    } on FileRejectedException catch (error) {
      return WriteRefused(error.message);
    } on Exception catch (error, stack) {
      logger.error('Écriture impossible', error: error, stack: stack);
      return const WriteRefused(AsyncViewModel.genericFailure);
    } finally {
      _busy = false;
      notifySafely();
    }
  }
}
