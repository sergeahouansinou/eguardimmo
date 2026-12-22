import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/utils/image_header.dart';
import '../../forms/number_input.dart';
import '../../visits/listings/models/listing.dart';
import '../../visits/listings/models/listing_enums.dart';
import '../../visits/listings/services/listings_service.dart';
import '../../visits/listings/viewmodels/listing_errors.dart';
import '../models/catalog_models.dart';
import '../models/country_catalog.dart';
import '../models/drafts.dart';
import '../models/property.dart';
import '../models/property_address.dart';
import '../models/property_kind.dart';
import '../models/property_wizard_args.dart';
import '../models/unit.dart';
import '../models/wizard_form.dart';
import '../models/wizard_validation.dart';
import '../services/catalog_service.dart';
import '../services/listing_photos_service.dart';
import '../services/properties_service.dart';
import '../services/units_service.dart';
import 'write_guard.dart';

enum WizardStage(final String label, final String failed) {
  site('le site', 'Le site n’a pas pu être enregistré'),
  lot('le lot', 'Le lot n’a pas pu être enregistré'),
  listing('l’annonce', 'L’annonce n’a pas pu être enregistrée'),
  photos('les photos', 'Les photos n’ont pas toutes pu être envoyées'),
}

class const WizardFailure(final WizardStage stage, final String message) {}

class const WizardSeed({
  required final String currency,
  required final String country,
  final UnitDetail? unit,
  final PropertyDetail? property,
  final Listing? listing,
}) {}

class PropertyWizardViewModel(
  final PropertiesService _properties,
  final UnitsService _units,
  final CatalogService _catalog,
  final ListingsService _listings,
  final ListingPhotosService _photos,
  final String organization,
  final PropertyWizardArgs args, {
  super.logger,
}) extends AsyncViewModel<WizardSeed> {
  static const _aliases = {
    'name': 'title',
    'title': 'title',
    'address.line1': 'line1',
    'address.postal_code': 'postal',
    'address.city': 'city',
    'surface_hundredths': 'area',
    'area_m2': 'area',
    'floor': 'floor',
    'price_minor': 'price',
    'deposit_minor': 'deposit',
    'min_nights': 'minNights',
    'capacity': 'capacity',
    'description': 'description',
  };

  WizardForm? _form;
  String? propertyId;
  String? unitId;
  Listing? listing;
  PropertyDetail? _property;
  UnitDetail? _unit;
  String? _cityId;
  String? _siteSig;
  String? _lotSig;
  String? _listingSig;
  bool _busy = false;
  bool _done = false;
  WizardFailure? failure;
  Map<String, String> fieldErrors = const {};
  final Set<WizardStage> completed = {};

  WizardForm get form => _form!;
  bool get isEdit => args.isEdit;
  bool get busy => _busy;
  bool get done => _done;
  String get currency => state.dataOrNull?.currency ?? 'XOF';

  int get photoCount => form.photos.length;

  @override
  Future<WizardSeed> fetch() async {
    final currency = await _listings.currency(organization);
    final id = args.unitId;
    if (id == null) {
      final country = _form?.country ?? await _defaultCountry();
      _form ??= WizardForm(kind: args.kind, country: country);
      return WizardSeed(currency: currency, country: country);
    }
    final unit = await _units.unit(organization, id);
    final property = await _properties.property(
      organization,
      unit.summary.propertyId,
    );
    final found = await _listings.listingForUnit(organization, id);
    _unit = unit;
    _property = property;
    listing = found;
    propertyId = property.id;
    unitId = id;
    _form = _seed(unit, property, found);
    _siteSig = _sigSite();
    _lotSig = _sigLot();
    _listingSig = found == null ? null : _sigListing();
    return WizardSeed(
      currency: currency,
      country: property.address.country,
      unit: unit,
      property: property,
      listing: found,
    );
  }

  Future<String> _defaultCountry() async {
    final existing = await _properties.properties(organization);
    return existing.items.firstOrNull?.address.country ??
        CountryCatalog.defaultCode;
  }

  WizardForm _seed(UnitDetail unit, PropertyDetail property, Listing? found) {
    final summary = unit.summary;
    final form =
        WizardForm(
            kind: PropertyKind.forUnitType(summary.type.key),
            country: property.address.country,
          )
          ..line1 = property.address.line1
          ..postal = property.address.postalCode
          ..city = property.address.city
          ..title = found?.title ?? property.name
          ..floor = summary.floor ?? 0
          ..rooms = _int(summary.characteristics['rooms']) ?? 0
          ..bedrooms = _int(summary.characteristics['bedrooms']) ?? 0
          ..bathrooms = _int(summary.characteristics['bathrooms']) ?? 0;
    final surface = summary.surfaceHundredths;
    if (surface != null) {
      form.area = NumberInput.minorToText(surface, decimals: 2);
    }
    if (found != null) {
      final decimals = found.price?.currency == null
          ? 0
          : _decimals(found.price!.currency);
      form
        ..category = found.category
        ..monthly = found.kind == ListingKind.longTerm
        ..price = found.price == null
            ? ''
            : NumberInput.minorToText(found.price!.minor, decimals: decimals)
        ..deposit = found.deposit == null
            ? ''
            : NumberInput.minorToText(found.deposit!.minor, decimals: decimals)
        ..minNights = found.kind == ListingKind.shortStay
            ? '${found.minNights}'
            : ''
        ..capacity = found.capacity ?? 0
        ..description = found.description ?? ''
        ..cancellation = found.cancellationPolicy
        ..amenities.addAll(found.amenities);
      for (final photo in found.photos) {
        form.photos.add(
          WizardPhoto(
            bytes: Uint8List(0),
            name: photo.id,
            mimeType: '',
            uploadedId: photo.id,
          ),
        );
      }
    }
    return form;
  }

  static int _decimals(String currency) => switch (currency) {
    'XOF' || 'XAF' || 'JPY' => 0,
    _ => 2,
  };

  static int? _int(Object? value) => value is int ? value : null;

  void changed() => notifySafely();

  Map<String, String> check(WizardStep step) =>
      WizardValidation.check(step, form, currency: currency);

  bool get kindLocked => listing != null;

  void edited(String key) {
    if (fieldErrors.containsKey(key)) {
      fieldErrors = {...fieldErrors}..remove(key);
      notifySafely();
    }
  }

  static String? checkPhoto(Uint8List bytes, {required int existing}) {
    if (existing >= ListingPhotosService.maxPerListing) {
      return 'Une annonce accepte ${ListingPhotosService.maxPerListing} photos au plus.';
    }
    final header = ImageHeaders.parse(bytes);
    if (header == null) {
      return 'Format non pris en charge : seules les images JPEG, PNG et WebP sont acceptées.';
    }
    if (bytes.length > ListingPhotosService.maxBytes) {
      return 'Photo trop lourde : 5 Mo au maximum.';
    }
    if (header.width < 200 || header.height < 200) {
      return 'Photo trop petite : 200 px au moins sur chaque côté.';
    }
    return null;
  }

  String? addPhoto(Uint8List bytes, String name) {
    final problem = checkPhoto(bytes, existing: photoCount);
    if (problem != null) return problem;
    final format = ImageHeaders.parse(bytes)!.format;
    form.photos.add(
      WizardPhoto(bytes: bytes, name: name, mimeType: format.mimeType),
    );
    notifySafely();
    return null;
  }

  Future<String?> removePhoto(WizardPhoto photo) async {
    final remote = photo.uploadedId;
    final target = listing;
    if (remote != null && target != null) {
      try {
        await _photos.delete(organization, target.id, remote);
      } on ApiException catch (error) {
        return ApiErrorText.of(error);
      }
    }
    form.photos.remove(photo);
    notifySafely();
    return null;
  }

  Future<bool> submit() async {
    if (_busy) return false;
    final invalid = WizardValidation.firstInvalid(form, currency: currency);
    if (invalid != null) return false;
    _busy = true;
    failure = null;
    fieldErrors = const {};
    notifySafely();
    try {
      final ok =
          await _site() && await _lot() && await _listing() && await _upload();
      _done = ok;
      return ok;
    } finally {
      _busy = false;
      notifySafely();
    }
  }

  Future<bool> _stage(WizardStage stage, Future<void> Function() run) async {
    try {
      await run();
      completed.add(stage);
      return true;
    } on ApiException catch (error) {
      final text = switch (stage) {
        WizardStage.listing => ListingErrors.text(error),
        WizardStage.photos => _photoText(error),
        _ => PropertiesErrors.of(error),
      };
      fieldErrors = _mapErrors(error.fieldErrors);
      failure = WizardFailure(stage, '${stage.failed} : $text');
      return false;
    } on _StageFailure catch (error) {
      failure = WizardFailure(stage, '${stage.failed} : ${error.message}');
      return false;
    } on Exception catch (error, stack) {
      logger.error('Assistant : étape en échec', error: error, stack: stack);
      failure = WizardFailure(
        stage,
        '${stage.failed} : ${AsyncViewModel.genericFailure}',
      );
      return false;
    }
  }

  Map<String, String> _mapErrors(Map<String, List<String>> raw) {
    final mapped = <String, String>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      final field = _aliases[key] ?? _aliases[key.split('.').first];
      if (field != null && value.isNotEmpty) mapped[field] = value.first;
    }
    return mapped;
  }

  static String _photoText(ApiException error) => switch (error.code) {
    'photo_invalid' =>
      'photo refusée (JPEG, PNG ou WebP, 200 à 8 000 px, 5 Mo).',
    'photo_limit_reached' => '12 photos au maximum par annonce.',
    'photo_processing_busy' =>
      'traitement en cours, réessayez dans un instant.',
    _ => ApiErrorText.of(error),
  };

  PropertyAddress get _address => PropertyAddress(
    line1: form.line1,
    postalCode: form.postal,
    city: form.city,
    country: form.country,
  );

  Future<bool> _site() => _stage(WizardStage.site, () async {
    final current = _property;
    if (current == null) {
      final created = await _properties.create(
        organization,
        PropertyDraft(
          name: form.title,
          type: form.kind.siteType,
          address: _address,
          customFields: const {},
          tagIds: const [],
        ),
      );
      propertyId = created.id;
      _property = created;
      _siteSig = _sigSite();
      return;
    }
    if (_siteSig == _sigSite()) return;
    final next = _address;
    _property = await _properties.update(
      organization,
      current.id,
      PropertyDraft(
        name: form.kind.hasUnit ? current.name : form.title,
        type: current.type,
        address: PropertyAddress(
          line1: next.line1,
          line2: current.address.line2,
          postalCode: next.postalCode,
          city: next.city,
          country: next.country,
        ),
        customFields: current.customFields,
        tagIds: [for (final tag in current.tags) tag.id],
      ),
      lockVersion: current.lockVersion,
    );
    _siteSig = _sigSite();
  });

  Map<String, Object?> get _characteristics => form.kind.hasRooms
      ? {
          if (form.rooms > 0) 'rooms': form.rooms,
          'bedrooms': form.bedrooms,
          'bathrooms': form.bathrooms,
        }
      : const {};

  Future<bool> _lot() async {
    if (!form.kind.hasUnit) return true;
    return _stage(WizardStage.lot, () async {
      final current = _unit;
      final property = propertyId!;
      if (current == null) {
        final term = await _unitType();
        final created = await _units.create(
          organization,
          UnitDraft(
            propertyId: property,
            unitTypeTermId: term.id,
            reference: 'A1',
            floor: form.kind.hasFloor ? form.floor : null,
            surfaceHundredths: form.areaHundredths,
            characteristics: _characteristics,
            customFields: const {},
            tagIds: const [],
          ),
        );
        _unit = created;
        unitId = created.id;
        _lotSig = _sigLot();
        return;
      }
      if (_lotSig == _sigLot()) return;
      final summary = current.summary;
      _unit = await _units.update(
        organization,
        current.id,
        UnitDraft(
          propertyId: property,
          parentUnitId: summary.parentUnitId,
          unitTypeTermId: summary.type.id,
          reference: summary.reference,
          floor: form.kind.hasFloor ? form.floor : summary.floor,
          surfaceHundredths: form.areaHundredths,
          characteristics: {...summary.characteristics, ..._characteristics},
          customFields: summary.customFields,
          tagIds: [for (final tag in current.tags) tag.id],
        ),
        lockVersion: summary.lockVersion,
        originalParentId: summary.parentUnitId,
        originalTypeId: summary.type.id,
      );
      _lotSig = _sigLot();
    });
  }

  Future<CatalogTerm> _unitType() async {
    final key = form.kind.unitTypeKey;
    for (final term in await _catalog.terms(organization, 'unit_type')) {
      if (term.key == key) return term;
    }
    throw _StageFailure(
      'le type « ${form.kind.label} » est absent du catalogue.',
    );
  }

  Future<bool> _listing() async {
    if (!form.kind.hasUnit) return true;
    return _stage(WizardStage.listing, () async {
      final cityId = await _resolveCity();
      final current = listing;
      if (current == null) {
        listing = await _listings.create(
          organization,
          form.listingDraft(
            currency: currency,
            cityId: cityId,
            unitId: unitId,
            linkUnit: true,
          ),
        );
        _listingSig = _sigListing();
        return;
      }
      if (_listingSig == _sigListing()) return;
      listing = await _listings.update(
        organization,
        current.id,
        form.listingDraft(
          currency: currency,
          cityId: cityId ?? current.cityId,
          unitId: unitId,
        ),
        lockVersion: current.lockVersion,
      );
      _listingSig = _sigListing();
    });
  }

  String _sigSite() =>
      '${form.kind.hasUnit ? '' : form.title.trim()}|${form.line1.trim()}|'
      '${form.postal.trim()}|${form.city.trim()}|${form.country}';

  String _sigLot() =>
      '${form.areaHundredths}|${form.kind.hasFloor ? form.floor : ''}|'
      '${jsonEncode(_characteristics)}';

  String _sigListing() => jsonEncode(
    form
        .listingDraft(currency: currency, cityId: null, unitId: null)
        .toJson(lockVersion: 0),
  );

  Future<String?> _resolveCity() async {
    final cached = _cityId;
    if (cached != null) return cached;
    final name = form.city.trim().toLowerCase();
    for (final option in await _listings.cities(organization, form.city)) {
      if (option.name.toLowerCase() == name) return _cityId = option.id;
    }
    return null;
  }

  Future<bool> _upload() async {
    final target = listing;
    if (target == null) return true;
    var ok = true;
    for (final photo in form.photos) {
      if (photo.uploadedId != null) continue;
      final sent = await _stage(WizardStage.photos, () async {
        final created = await _photos.upload(
          organization,
          target.id,
          bytes: photo.bytes,
          name: photo.name,
          mimeType: photo.mimeType,
        );
        photo.uploadedId = created.id;
        photo.error = null;
      });
      if (!sent) {
        photo.error = failure?.message;
        ok = false;
        break;
      }
    }
    return ok;
  }
}

class const _StageFailure(final String message) implements Exception {}
