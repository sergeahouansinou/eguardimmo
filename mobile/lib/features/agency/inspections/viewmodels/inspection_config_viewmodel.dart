import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/inspection_catalog.dart';
import '../services/inspection_lookup_service.dart';

/// Configuration des états des lieux (planche 111) : zones et types
/// d'éléments proposés à la saisie. Le catalogue de base est en lecture seule.
class InspectionConfigViewModel(
  final InspectionLookupService _lookup,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<InspectionCatalogs>
    with IdempotentWrites<InspectionCatalogs> {
  static const nameRequired = 'Le nom est obligatoire.';
  static const floorInvalid = 'Étage invalide : un nombre de -5 à 60.';

  CatalogKind _kind = CatalogKind.zone;

  CatalogKind get kind => _kind;

  void selectKind(CatalogKind value) {
    _kind = value;
    notifySafely();
  }

  List<CatalogEntry> entries(InspectionCatalogs catalogs) =>
      _kind == CatalogKind.zone ? catalogs.zones : catalogs.types;

  @override
  Future<InspectionCatalogs> fetch() async {
    return _lookup.catalogs(organization);
  }

  String? nameError(String name) => name.trim().isEmpty ? nameRequired : null;

  /// Étage vide ou illisible : zéro, comme la maquette. Hors de -5 à 60 : refusé ici.
  static int? parseFloor(String text) {
    final value = text.trim();
    if (value.isEmpty) return 0;
    final floor = int.tryParse(value) ?? 0;
    return floor < -5 || floor > 60 ? null : floor;
  }

  Future<WriteResult> save({
    required String name,
    required String floorText,
    CatalogEntry? editing,
  }) async {
    final floor = _kind == CatalogKind.zone ? parseFloor(floorText) : null;
    if (_kind == CatalogKind.zone && floor == null) {
      return const WriteRefused(floorInvalid);
    }
    final result = await write(
      'save|${_kind.path}|${editing?.id}|$name|$floor',
      (_) async {
        if (editing == null) {
          await _lookup.createEntry(
            organization,
            _kind,
            name.trim(),
            floor: floor,
          );
        } else {
          await _lookup.updateEntry(
            organization,
            _kind,
            editing.id,
            name.trim(),
            floor: floor,
          );
        }
      },
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> remove(CatalogEntry entry) async {
    final result = await write(
      'remove|${_kind.path}|${entry.id}',
      (_) => _lookup.deleteEntry(organization, _kind, entry.id),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 404)) {
      await load();
    }
    return result;
  }
}
