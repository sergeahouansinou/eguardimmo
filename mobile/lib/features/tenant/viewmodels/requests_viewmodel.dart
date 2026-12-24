import 'dart:typed_data';

import '../../../core/services/api_exception.dart';
import '../../../core/services/file_rejected_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/idempotency_key.dart';
import '../../../core/utils/image_header.dart';
import '../models/tenant_intervention.dart';
import '../services/tenant_maintenance_service.dart';

class RequestsViewModel(final TenantMaintenanceService _service, {super.logger})
    extends AsyncViewModel<List<TenantIntervention>> {
  @override
  Future<List<TenantIntervention>> fetch() => _service.list();
}

class RequestDetailViewModel(
  final TenantMaintenanceService _service,
  final String id, {
  super.logger,
}) extends AsyncViewModel<TenantIntervention> {
  static const maxPhotoBytes = 10 * 1024 * 1024;
  static const unsupportedPhoto =
      'Ce format d’image n’est pas accepté. Choisissez une photo JPEG, PNG ou WebP.';
  static const oversizedPhoto = 'Cette photo dépasse 10 Mo.';
  static const actionInProgress =
      'Une action est déjà en cours sur cette demande. Réessayez dans un instant.';
  static const maxCachedFiles = 12;

  bool _busy = false;
  bool _uploading = false;
  final Map<String, Future<Uint8List>> _files = {};

  bool get busy => _busy;
  bool get uploading => _uploading;

  /// Une photo déjà reçue n'est pas retéléchargée en changeant d'onglet ; un
  /// échec sort du cache pour que « Réessayer » relance la requête.
  Future<Uint8List> file(String fileId) {
    if (_files.remove(fileId) case final cached?) {
      _files[fileId] = cached;
      return cached;
    }
    final pending = _fetchFile(fileId);
    _files[fileId] = pending;
    while (_files.length > maxCachedFiles) {
      _files.remove(_files.keys.first)?.ignore();
    }
    return pending;
  }

  Future<Uint8List> _fetchFile(String fileId) async {
    try {
      final bytes = await _service.file(id, fileId);
      if (!ImageHeaders.displayable(bytes)) {
        throw const FileRejectedException(
          FileRejectedException.unreadableImage,
        );
      }
      return bytes;
    } on Object {
      _files.removeWhere((key, _) => key == fileId);
      rethrow;
    }
  }

  /// Le format est lu dans les octets, pas dans le nom du fichier ; le
  /// serveur refait la vérification.
  Future<String?> uploadPhoto(Uint8List bytes) async {
    if (_busy) return actionInProgress;
    final header = ImageHeaders.parse(bytes);
    if (header == null) return unsupportedPhoto;
    if (bytes.length > maxPhotoBytes ||
        header.pixels > ImageHeaders.maxPixels) {
      return oversizedPhoto;
    }
    _uploading = true;
    try {
      return await _act(() => _service.uploadPhoto(id, bytes, header.format));
    } finally {
      _uploading = false;
      notifySafely();
    }
  }

  @override
  Future<TenantIntervention> fetch() => _service.show(id);

  String _commentKey = IdempotencyKey.generate();
  String? _commentKeyText;

  /// Renvoie le message d'erreur, ou null quand le serveur a accepté. La vue
  /// affichée est toujours celle que le serveur renvoie. La clé d'idempotence
  /// d'un commentaire suit son texte et survit aux échecs incertains.
  Future<String?> comment(String text) {
    final clean = text.trim();
    if (_commentKeyText != clean) {
      _commentKey = IdempotencyKey.generate();
      _commentKeyText = clean;
    }
    final key = _commentKey;
    return _act(
      () => _service.comment(id, clean, idempotencyKey: key),
      onResolved: (failure) {
        if (failure == null || IdempotencyKey.isDefinitiveRefusal(failure)) {
          _commentKeyText = null;
        }
      },
    );
  }

  Future<String?> cancel() => _act(() => _service.cancel(id));

  Future<String?> confirmVisit(String visitId) =>
      _act(() => _service.confirmVisit(id, visitId));

  Future<String?> requestReschedule(
    String visitId, {
    required DateTime day,
    required String slot,
  }) => _act(
    () => _service.requestReschedule(
      id,
      visitId,
      requestedOn: Formatters.isoDate(day),
      slot: slot,
    ),
  );

  Future<String?> _act(
    Future<TenantIntervention> Function() action, {
    void Function(ApiException? failure)? onResolved,
  }) async {
    if (_busy) return null;
    _busy = true;
    notifySafely();
    try {
      replaceData(await action());
      onResolved?.call(null);
      return null;
    } on ApiException catch (error) {
      onResolved?.call(error);
      return error.message;
    } on Exception catch (error, stack) {
      logger.error(
        'Action sur la demande impossible',
        error: error,
        stack: stack,
      );
      return AsyncViewModel.genericFailure;
    } finally {
      _busy = false;
      notifySafely();
    }
  }
}
