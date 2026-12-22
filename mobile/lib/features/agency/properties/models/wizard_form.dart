import 'dart:typed_data';

import '../../../../core/utils/formatters.dart';
import '../../forms/number_input.dart';
import '../../visits/listings/models/listing_draft.dart';
import '../../visits/listings/models/listing_enums.dart';
import 'property_kind.dart';

enum WizardStep(final String label) {
  details('Détails'),
  price('Prix'),
  rooms('Pièces'),
  extras('Plus'),
  gallery('Galerie'),
}

class WizardPhoto({
  required final Uint8List bytes,
  required final String name,
  required final String mimeType,
  var String? uploadedId,
}) {
  String? error;

  bool get isRemote => bytes.isEmpty;
}

/// Saisies de l'assistant : identiques en création et en édition.
class WizardForm({
  required var PropertyKind kind,
  required var String country,
}) {
  static const counterMax = 50;
  static const floorMin = -20;
  static const floorMax = 300;
  static const areaMax = 5000;

  ListingCategory category = ListingCategory.apartment;
  String line1 = '';
  String postal = '';
  String city = '';
  String title = '';
  String area = '';
  bool monthly = true;
  String price = '';
  String deposit = '';
  String minNights = '';
  int rooms = 1;
  int bedrooms = 0;
  int bathrooms = 1;
  int capacity = 0;
  int floor = 0;
  final Set<Amenity> amenities = {};
  String description = '';
  CancellationPolicy cancellation = CancellationPolicy.flexible;
  final List<WizardPhoto> photos = [];

  List<WizardStep> get steps =>
      kind.hasUnit ? WizardStep.values : const [WizardStep.details];

  int? get areaHundredths => NumberInput.minor(area, decimals: 2);

  int? get areaM2 {
    final hundredths = areaHundredths;
    return hundredths == null ? null : (hundredths / 100).round();
  }

  ListingDraft listingDraft({
    required String currency,
    required String? cityId,
    required String? unitId,
    bool linkUnit = false,
  }) {
    final decimals = Formatters.decimalsFor(currency);
    final nightly = !monthly;
    return ListingDraft(
      kind: nightly ? ListingKind.shortStay : ListingKind.longTerm,
      category: category,
      cancellationPolicy: cancellation,
      title: title.trim(),
      description: description.trim().isEmpty ? null : description.trim(),
      cityId: cityId,
      priceMinor: NumberInput.minor(price, decimals: decimals),
      depositMinor: deposit.trim().isEmpty
          ? null
          : NumberInput.minor(deposit, decimals: decimals),
      capacity: capacity == 0 ? null : capacity,
      areaM2: areaM2,
      rooms: kind.hasRooms && rooms > 0 ? rooms : null,
      amenities: amenities.toList(),
      minNights: nightly ? NumberInput.integer(minNights) ?? 1 : 1,
      unitId: unitId,
      linkUnit: linkUnit,
    );
  }
}
