import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/inspection_catalog.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_element.dart';
import '../services/agency_inspections_service.dart';
import '../services/inspection_lookup_service.dart';

/// Ajout d'un élément à un état des lieux en cours (planche 109). Le
/// `client_id` est la clé d'idempotence : un renvoi ne duplique pas la ligne.
class InspectionElementViewModel(
  final AgencyInspectionsService _service,
  final InspectionLookupService _lookup,
  final String organization,
  final String inspectionId, {
  super.logger,
}) extends AsyncViewModel<InspectionCatalogs>
    with IdempotentWrites<InspectionCatalogs> {
  static final RegExp _meterPattern = RegExp(r'^\d{1,11}([.,]\d{1,3})?$');
  static const zoneRequired = 'Choisissez la pièce inspectée.';
  static const typeRequired = 'Choisissez le type d’élément.';
  static const conditionRequired = 'Choisissez l’état de l’élément.';
  static const meterInvalid = 'Saisissez un nombre, par exemple 142,38.';
  static const photoLimit = 'Maximum 5 photos';

  CatalogEntry? _zone;
  CatalogEntry? _type;
  ElementCondition? _condition;
  String _comment = '';
  String _meter = '';
  final List<ElementPhotoUpload> _photos = [];
  bool _tried = false;

  CatalogEntry? get zone => _zone;
  CatalogEntry? get type => _type;
  ElementCondition? get condition => _condition;
  List<ElementPhotoUpload> get photos => List.unmodifiable(_photos);

  @override
  Future<InspectionCatalogs> fetch() async {
    return _lookup.catalogs(organization);
  }

  String? get zoneError => _tried && _zone == null ? zoneRequired : null;
  String? get typeError => _tried && _type == null ? typeRequired : null;
  String? get conditionError =>
      _tried && _condition == null ? conditionRequired : null;

  String? get meterError {
    final value = _meter.trim();
    return value.isEmpty || _meterPattern.hasMatch(value) ? null : meterInvalid;
  }

  bool get canAddPhoto => _photos.length < ElementDraft.maxPhotos;

  void selectZone(CatalogEntry value) {
    _zone = value;
    notifySafely();
  }

  void selectType(CatalogEntry value) {
    _type = value;
    notifySafely();
  }

  void selectCondition(ElementCondition value) {
    _condition = value;
    notifySafely();
  }

  void setComment(String value) => _comment = value;

  void setMeter(String value) {
    _meter = value;
    notifySafely();
  }

  bool addPhoto(ElementPhotoUpload photo) {
    if (!canAddPhoto) return false;
    _photos.add(photo);
    notifySafely();
    return true;
  }

  void removePhoto(int index) {
    _photos.removeAt(index);
    notifySafely();
  }

  /// Crée l'entrée de catalogue puis la sélectionne. Renvoie le refus du
  /// serveur (nom déjà pris, limite atteinte), jamais une réussite muette.
  Future<WriteResult> createEntry(CatalogKind kind, String name) async {
    CatalogEntry? created;
    final result = await write('catalog|${kind.path}|$name', (_) async {
      created = await _lookup.createEntry(organization, kind, name.trim());
    });
    final entry = created;
    final catalogs = state.dataOrNull;
    if (result is WriteDone && entry != null && catalogs != null) {
      replaceData(
        kind == CatalogKind.zone
            ? InspectionCatalogs(
                zones: [...catalogs.zones, entry],
                types: catalogs.types,
              )
            : InspectionCatalogs(
                zones: catalogs.zones,
                types: [...catalogs.types, entry],
              ),
      );
      kind == CatalogKind.zone ? selectZone(entry) : selectType(entry);
    }
    return result;
  }

  Future<WriteResult?> submit() async {
    _tried = true;
    notifySafely();
    final zone = _zone;
    final type = _type;
    final condition = _condition;
    if (zone == null ||
        type == null ||
        condition == null ||
        meterError != null) {
      return null;
    }
    final draft = ElementDraft(
      zone: zone.name,
      type: type.name,
      condition: condition,
      comment: _comment,
      meterReading: _meter,
      photos: List.of(_photos),
    );
    return write(
      draft.fingerprint,
      (key) =>
          _service.addElement(organization, inspectionId, draft, clientId: key),
    );
  }
}
