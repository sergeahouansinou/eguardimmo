import 'dart:typed_data';

import '../../../core/services/api_exception.dart';
import '../../../core/services/photo_picker.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/idempotency_key.dart';
import '../../../core/utils/image_header.dart';
import '../models/report_option.dart';
import '../models/tenant_intervention.dart';
import '../services/tenant_maintenance_service.dart';

class NewRequestViewModel(
  final TenantMaintenanceService _service, {
  super.logger,
}) extends AsyncViewModel<List<ReportOption>> {
  static const maxPhotos = 6;
  static const maxPhotoBytes = 10 * 1024 * 1024;
  static const unsupportedPhoto =
      'Ce format d’image n’est pas accepté. Choisissez une photo JPEG, PNG ou WebP.';
  static const oversizedPhoto = 'Cette photo dépasse 10 Mo.';
  static const tooManyPhotos = 'Vous pouvez joindre 6 photos au plus.';

  final List<PickedPhoto> _photos = [];
  int _failedPhotos = 0;
  ReportOption? _option;
  Choice? _unit;
  bool _commonArea = false;
  Choice? _nature;
  Urgency? _urgency;
  bool _submitting = false;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};
  String _idempotencyKey = IdempotencyKey.generate();

  ReportOption? get option =>
      _option ??
      (state.dataOrNull?.length == 1 ? state.dataOrNull!.first : null);

  /// Un bail à un seul lot : ce lot est le lieu par défaut, sauf si le
  /// locataire choisit les parties communes.
  Choice? get unit =>
      _unit ??
      (!_commonArea && option?.units.length == 1 ? option!.units.single : null);

  bool get placeChoice =>
      (option?.units.length ?? 0) +
          (option?.commonAreaAllowed ?? false ? 1 : 0) >
      1;
  bool get commonArea => _commonArea;
  Choice? get nature => _nature;
  Urgency? get urgency => _urgency;
  bool get submitting => _submitting;
  String? get error => _error;

  List<PickedPhoto> get photos => List.unmodifiable(_photos);

  /// Photos que le serveur a refusées après la création de la demande.
  int get failedPhotos => _failedPhotos;

  /// Le format est lu dans les octets, pas dans le nom du fichier ; le
  /// serveur refait la vérification à l'envoi.
  String? addPhoto(PickedPhoto photo) {
    if (_photos.length >= maxPhotos) return tooManyPhotos;
    final header = ImageHeaders.parse(photo.bytes);
    if (header == null) return unsupportedPhoto;
    if (photo.bytes.length > maxPhotoBytes ||
        header.pixels > ImageHeaders.maxPixels) {
      return oversizedPhoto;
    }
    _photos.add(photo);
    notifySafely();
    return null;
  }

  void removePhoto(int index) {
    if (index < 0 || index >= _photos.length) return;
    _photos.removeAt(index);
    notifySafely();
  }

  String? fieldError(String field) => _fieldErrors[field]?.firstOrNull;

  @override
  Future<List<ReportOption>> fetch() => _service.options();

  /// Le dernier signalement du locataire, pour reprendre son type et son lieu.
  Future<TenantIntervention?> latestRequest() async {
    final all = await _service.list()
      ..sort((a, b) => b.reportedOn.compareTo(a.reportedOn));
    return all.firstOrNull;
  }

  void selectLease(ReportOption option) {
    _option = option;
    _unit = null;
    _commonArea = false;
    _nature = null;
    notifySafely();
  }

  void selectNature(Choice nature) {
    _nature = nature;
    notifySafely();
  }

  void selectUnit(Choice? unit) {
    _unit = unit;
    _commonArea = false;
    notifySafely();
  }

  void selectCommonArea() {
    _commonArea = true;
    _unit = null;
    notifySafely();
  }

  void selectUrgency(Urgency? urgency) {
    _urgency = urgency;
    notifySafely();
  }

  Future<TenantIntervention> _sendPhotos(TenantIntervention created) async {
    var latest = created;
    _failedPhotos = 0;
    for (final photo in _photos) {
      final Uint8List bytes = photo.bytes;
      final header = ImageHeaders.parse(bytes);
      if (header == null) {
        _failedPhotos++;
        continue;
      }
      try {
        latest = await _service.uploadPhoto(created.id, bytes, header.format);
      } on Exception catch (failure, stack) {
        logger.error(
          'Photo du signalement refusée',
          error: failure,
          stack: stack,
        );
        _failedPhotos++;
      }
    }
    _photos.clear();
    return latest;
  }

  /// Renvoie la demande créée, ou null avec [error] / [fieldError]. La clé
  /// d'idempotence survit à une coupure réseau, un délai ou une panne serveur
  /// (le nouvel essai ne crée pas de doublon) mais change après un refus
  /// définitif (4xx), car le formulaire sera modifié.
  Future<TenantIntervention?> submit({
    required String title,
    required String description,
    required String room,
    required String availability,
  }) async {
    final option = this.option;
    final nature = _nature;
    if (_submitting || option == null || nature == null) return null;
    _submitting = true;
    _error = null;
    _fieldErrors = const {};
    notifySafely();
    try {
      final created = await _service.create(
        NewRequest(
          leaseId: option.leaseId,
          natureTermId: nature.id,
          title: title.trim(),
          description: description.trim(),
          unitId: unit?.id,
          commonArea: _commonArea,
          urgency: _urgency,
          room: room.trim().isEmpty ? null : room.trim(),
          availability: availability.trim().isEmpty
              ? null
              : availability.trim(),
        ),
        idempotencyKey: _idempotencyKey,
      );
      _idempotencyKey = IdempotencyKey.generate();
      return await _sendPhotos(created);
    } on ApiException catch (failure) {
      if (IdempotencyKey.isDefinitiveRefusal(failure)) {
        _idempotencyKey = IdempotencyKey.generate();
      }
      _error = failure.message;
      _fieldErrors = failure.fieldErrors;
      return null;
    } on Exception catch (failure, stack) {
      logger.error('Signalement impossible', error: failure, stack: stack);
      _error = AsyncViewModel.genericFailure;
      return null;
    } finally {
      _submitting = false;
      notifySafely();
    }
  }
}
