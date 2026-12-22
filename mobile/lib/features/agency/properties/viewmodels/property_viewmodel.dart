import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/catalog_models.dart';
import '../models/ownership.dart';
import '../models/property.dart';
import '../models/property_contact.dart';
import '../models/unit.dart';
import '../models/unit_photo.dart';
import '../services/catalog_service.dart';
import '../services/ownerships_service.dart';
import '../services/properties_service.dart';
import '../services/unit_photos_service.dart';
import '../services/units_service.dart';
import 'write_guard.dart';

class const PropertyPage({
  required final PropertyDetail detail,
  required final List<FieldValueText> fields,
  final String? fieldsNotice,
}) {}

class PropertyViewModel(
  final PropertiesService _service,
  final CatalogService _catalog,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<PropertyPage> with GuardedWrites<PropertyPage> {
  @override
  Future<PropertyPage> fetch() async {
    final detail = await _service.property(organization, id);
    try {
      return PropertyPage(
        detail: detail,
        fields: await _catalog.describe(
          organization,
          'property',
          detail.customFields,
        ),
      );
    } on ApiException catch (error) {
      return PropertyPage(
        detail: detail,
        fields: const [],
        fieldsNotice:
            'Champs personnalisés indisponibles : ${ApiErrorText.of(error)}',
      );
    }
  }

  Future<WriteOutcome> archive() =>
      guarded(() => _service.archive(organization, id));

  Future<WriteOutcome> restore() =>
      guarded(() => _service.restore(organization, id));
}

class PropertyContactsViewModel(
  final PropertiesService _service,
  final String organization,
  final String propertyId, {
  super.logger,
}) extends AsyncViewModel<List<PropertyContact>>
    with GuardedWrites<List<PropertyContact>> {
  @override
  Future<List<PropertyContact>> fetch() =>
      _service.contacts(organization, propertyId);

  Future<WriteOutcome> add({
    required String partyId,
    String? unitId,
    String? categoryId,
  }) => guarded(
    () => _service.addContact(
      organization,
      propertyId,
      partyId: partyId,
      unitId: unitId,
      categoryId: categoryId,
    ),
  );

  Future<WriteOutcome> remove(PropertyContact contact) => guarded(
    () => _service.removeContact(organization, propertyId, contact.id),
  );
}

class const LotPhotos({
  required final UnitSummary unit,
  required final List<UnitPhoto> photos,
}) {}

class PropertyPhotosViewModel(
  final UnitsService _units,
  final UnitPhotosService _photos,
  final String organization,
  final String propertyId, {
  super.logger,
}) extends AsyncViewModel<List<LotPhotos>> with GuardedWrites<List<LotPhotos>> {
  @override
  Future<List<LotPhotos>> fetch() async {
    final listing = await _units.units(organization, propertyId: propertyId);
    return [
      for (final unit in listing.items)
        if (unit.photoCount > 0)
          LotPhotos(
            unit: unit,
            photos: await _photos.photos(organization, unit.id),
          ),
    ];
  }

  Future<WriteOutcome> makeMain(String unitId, UnitPhoto photo) =>
      guarded(() => _photos.setCover(organization, unitId, photo.id));
}

class const PropertyOwnerRow({
  required final Ownership ownership,
  required final String unitReference,
  final String? partyName,
}) {}

class const PropertyOwnersPage({
  required final List<PropertyOwnerRow> rows,
  final String? namesNotice,
}) {}

typedef OwnedUnit = ({String id, String reference});

class PropertyOwnersViewModel(
  final OwnershipsService _service,
  final String organization,
  final List<OwnedUnit> units, {
  final DateTime Function() _now = DateTime.now,
  super.logger,
}) extends AsyncViewModel<PropertyOwnersPage> {
  @override
  Future<PropertyOwnersPage> fetch() async {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    final found = <(OwnedUnit, Ownership)>[];
    for (final unit in units) {
      for (final ownership in await _service.ownerships(
        organization,
        unit.id,
      )) {
        if (ownership.isInForceOn(today)) found.add((unit, ownership));
      }
    }
    final names = <String, String?>{};
    var missing = false;
    for (final partyId in {for (final (_, o) in found) o.partyId}) {
      try {
        names[partyId] = await _service.partyName(organization, partyId);
      } on ApiException {
        names[partyId] = null;
        missing = true;
      }
    }
    return PropertyOwnersPage(
      rows: [
        for (final (unit, ownership) in found)
          PropertyOwnerRow(
            ownership: ownership,
            unitReference: unit.reference,
            partyName: names[ownership.partyId],
          ),
      ],
      namesNotice: missing
          ? 'Le nom de certains propriétaires n’a pas pu être chargé. Actualisez pour réessayer.'
          : null,
    );
  }
}
