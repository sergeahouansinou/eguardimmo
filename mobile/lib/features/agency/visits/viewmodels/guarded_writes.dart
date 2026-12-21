import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';

sealed class const SaveResult<T>();

final class const Saved<T>(final T value) extends SaveResult<T>;

final class const SaveIgnored<T>() extends SaveResult<T>;

final class const SaveRefused<T>(
  final String message, {
  final int? status,
  final String? code,
  final Map<String, List<String>> fieldErrors = const {},
}) extends SaveResult<T>;

mixin GuardedWrites on ChangeNotifier {
  bool _busy = false;
  bool _closed = false;

  bool get busy => _busy;

  AppLogger get logger;

  @protected
  String explain(ApiException error) => ApiErrorText.of(error);

  @protected
  Future<SaveResult<T>> guarded<T>(
    Future<T> Function() send, {
    String? uncertainHint,
  }) async {
    if (_busy) return SaveIgnored<T>();
    _busy = true;
    _notify();
    try {
      return Saved<T>(await send());
    } on ApiException catch (error) {
      final status = error.statusCode;
      final uncertain = status == null || status >= 500;
      final message = explain(error);
      return SaveRefused<T>(
        uncertain && uncertainHint != null
            ? '$message $uncertainHint'
            : message,
        status: status,
        code: error.code,
        fieldErrors: error.fieldErrors,
      );
    } on Exception catch (error, stack) {
      logger.error('Écriture impossible', error: error, stack: stack);
      return SaveRefused<T>(AsyncViewModel.genericFailure);
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}

abstract final class PlanningErrors() {
  static const versionConflict = 'planning_version_conflict';
  static const cancelled = 'planning_event_cancelled';
  static const linkInvalid = 'planning_link_invalid';

  static String text(ApiException error) => switch (error.code) {
    versionConflict =>
      'Cette visite a été modifiée entre-temps. Vérifiez sa dernière version '
          'puis recommencez.',
    cancelled => 'Cette visite est annulée : elle ne peut plus être modifiée.',
    linkInvalid =>
      'Le bien ou le lot choisi n’est pas valable pour votre agence. '
          'Choisissez-les à nouveau.',
    _ => ApiErrorText.of(error),
  };
}
