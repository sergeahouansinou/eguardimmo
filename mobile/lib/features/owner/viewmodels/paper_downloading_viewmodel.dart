import 'dart:typed_data';
import 'dart:ui';

import '../../../core/services/api_exception.dart';
import '../../../core/services/file_rejected_exception.dart';
import '../../../core/services/file_sharer.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/api_error_text.dart';

/// Chargement d'un écran de pièces avec téléchargement : un fichier à la fois,
/// l'échec est rendu à l'appelant sous forme de message, jamais avalé.
abstract class PaperDownloadingViewModel<T>({
  required final FileSharer sharer,
  super.logger,
}) extends AsyncViewModel<T> {
  String? _busy;

  bool isBusy(String key) => _busy == key;

  bool get downloading => _busy != null;

  Future<String?> download(
    String key,
    Future<Uint8List> Function() load, {
    required String fileName,
    required String mimeType,
    Rect? origin,
  }) async {
    if (_busy != null) return null;
    _busy = key;
    notifySafely();
    try {
      final bytes = await load();
      await sharer.share(
        bytes,
        fileName: fileName,
        mimeType: mimeType,
        origin: origin,
      );
      return null;
    } on FileRejectedException catch (failure) {
      return failure.message;
    } on ApiException catch (failure) {
      return ApiErrorText.of(failure);
    } on Exception catch (failure, stack) {
      logger.error(
        'Téléchargement du document impossible',
        error: failure,
        stack: stack,
      );
      return AsyncViewModel.genericFailure;
    } finally {
      _busy = null;
      notifySafely();
    }
  }
}
