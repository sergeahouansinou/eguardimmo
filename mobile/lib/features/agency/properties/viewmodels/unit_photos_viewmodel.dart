import 'dart:typed_data';

import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/image_header.dart';
import '../models/unit_photo.dart';
import '../services/unit_photos_service.dart';
import 'write_guard.dart';

enum UploadStatus() {
  sending,
  failed,
}

class UploadAttempt(final String name, final Uint8List bytes) {
  UploadStatus status = UploadStatus.sending;
  String? error;
}

class UnitPhotosViewModel(
  final UnitPhotosService _service,
  final String organization,
  final String unitId, {
  super.logger,
}) extends AsyncViewModel<List<UnitPhoto>> with GuardedWrites<List<UnitPhoto>> {
  final List<UploadAttempt> _failed = [];
  UploadAttempt? _current;

  List<UploadAttempt> get failedUploads => List.unmodifiable(_failed);
  UploadAttempt? get uploading => _current;

  @override
  Future<List<UnitPhoto>> fetch() => _service.photos(organization, unitId);

  static String? check(Uint8List bytes, {required int existing}) {
    if (existing >= UnitPhoto.maxPerUnit) {
      return 'Ce lot a déjà ${UnitPhoto.maxPerUnit} photos : supprimez-en une avant d’en ajouter.';
    }
    if (ImageHeaders.parse(bytes) == null) {
      return 'Format non pris en charge : seules les images JPEG, PNG et WebP sont acceptées.';
    }
    if (bytes.length > UnitPhoto.maxBytes) {
      return 'Photo trop lourde (${Formatters.fileSize(bytes.length)}) : 8 Mo au maximum.';
    }
    return null;
  }

  Future<UploadAttempt> add(Uint8List bytes, String name) {
    final attempt = UploadAttempt(name, bytes);
    return _send(attempt);
  }

  Future<UploadAttempt> retry(UploadAttempt attempt) {
    _failed.remove(attempt);
    return _send(attempt);
  }

  void dismiss(UploadAttempt attempt) {
    _failed.remove(attempt);
    notifySafely();
  }

  Future<UploadAttempt> _send(UploadAttempt attempt) async {
    attempt
      ..status = UploadStatus.sending
      ..error = null;
    final existing = state.dataOrNull?.length ?? 0;
    final refusal = check(attempt.bytes, existing: existing);
    if (refusal != null) return _fail(attempt, refusal);
    final format = ImageHeaders.parse(attempt.bytes)?.format;
    if (format == null) return _fail(attempt, 'Format non pris en charge.');
    _current = attempt;
    notifySafely();
    final outcome = await guarded(
      () => _service.upload(
        organization,
        unitId,
        bytes: attempt.bytes,
        format: format,
      ),
    );
    _current = null;
    if (outcome is WriteRejected) return _fail(attempt, outcome.message);
    if (outcome is WriteSkipped) {
      return _fail(attempt, 'Un envoi est déjà en cours. Réessayez ensuite.');
    }
    notifySafely();
    return attempt;
  }

  UploadAttempt _fail(UploadAttempt attempt, String message) {
    attempt
      ..status = UploadStatus.failed
      ..error = message;
    _failed.add(attempt);
    notifySafely();
    return attempt;
  }

  Future<WriteOutcome> setCaption(UnitPhoto photo, String? caption) => guarded(
    () => _service.setCaption(organization, unitId, photo.id, caption),
  );

  Future<WriteOutcome> makeCover(UnitPhoto photo) =>
      guarded(() => _service.setCover(organization, unitId, photo.id));

  Future<WriteOutcome> remove(UnitPhoto photo) =>
      guarded(() => _service.delete(organization, unitId, photo.id));

  Future<WriteOutcome> move(UnitPhoto photo, {required int by}) {
    final photos = [...?state.dataOrNull];
    final from = photos.indexWhere((p) => p.id == photo.id);
    final to = from + by;
    if (from < 0 || to < 0 || to >= photos.length) {
      return Future.value(const WriteSkipped());
    }
    photos.insert(to, photos.removeAt(from));
    return guarded(
      () => _service.reorder(organization, unitId, [
        for (final p in photos) p.id,
      ]),
    );
  }
}
