import '../../../../../core/utils/path_ids.dart';
import 'listing_enums.dart';

class const ListingDraft({
  required final ListingKind kind,
  required final ListingCategory category,
  required final CancellationPolicy cancellationPolicy,
  final String? title,
  final String? description,
  final String? cityId,
  final String? neighbourhood,
  final int? priceMinor,
  final int? depositMinor,
  final int? capacity,
  final int? areaM2,
  final int? rooms,
  final List<Amenity> amenities = const [],
  final int minNights = 1,
  final String? unitId,
  final bool linkUnit = false,
}) {
  static const titleMax = 120;
  static const descriptionMax = 4000;
  static const neighbourhoodMax = 80;
  static const amountMax = 100000000;

  Map<String, Object?> toJson({int? lockVersion, bool creation = false}) => {
    if (creation) 'kind': kind.key,
    'lock_version': ?lockVersion,
    'category': category.key,
    'title': title,
    'description': description,
    'city_id': cityId == null ? null : PathIds.uuid(cityId!),
    'neighbourhood': neighbourhood,
    'price_minor': priceMinor,
    'deposit_minor': depositMinor,
    'capacity': capacity,
    'area_m2': areaM2,
    'rooms': rooms,
    'amenities': [for (final amenity in amenities) amenity.key],
    if (kind == ListingKind.shortStay) 'min_nights': minNights,
    'cancellation_policy': cancellationPolicy.key,
    if (linkUnit) 'unit_id': unitId == null ? null : PathIds.uuid(unitId!),
  };
}

abstract final class ListingRules() {
  static const _bracketsText = 'Les signes < et > ne sont pas acceptés.';

  static Map<String, String> check({
    required String title,
    required String description,
    required String neighbourhood,
    required bool priceInvalid,
    required int? priceMinor,
    required bool depositInvalid,
    required int? depositMinor,
    required int? capacity,
    required int? areaM2,
    required int? rooms,
    required int? minNights,
    required bool shortStay,
  }) {
    final errors = <String, String>{};
    _text(errors, 'title', title, ListingDraft.titleMax);
    _text(errors, 'description', description, ListingDraft.descriptionMax);
    _text(
      errors,
      'neighbourhood',
      neighbourhood,
      ListingDraft.neighbourhoodMax,
    );
    if (priceInvalid ||
        (priceMinor != null &&
            (priceMinor < 1 || priceMinor > ListingDraft.amountMax))) {
      errors['price_minor'] = 'Montant invalide.';
    }
    if (depositInvalid ||
        (depositMinor != null &&
            (depositMinor < 0 || depositMinor > ListingDraft.amountMax))) {
      errors['deposit_minor'] = 'Montant invalide.';
    }
    _range(errors, 'capacity', capacity, 1, 50);
    _range(errors, 'area_m2', areaM2, 1, 5000);
    _range(errors, 'rooms', rooms, 1, 50);
    if (shortStay) {
      if (minNights == null) {
        errors['min_nights'] = 'Indiquez un nombre de nuits.';
      } else {
        _range(errors, 'min_nights', minNights, 1, 365);
      }
    }
    return errors;
  }

  static void _text(
    Map<String, String> errors,
    String key,
    String value,
    int max,
  ) {
    if (value.trim().length > max) {
      errors[key] = '$max caractères au plus.';
    } else if (value.contains('<') || value.contains('>')) {
      errors[key] = _bracketsText;
    }
  }

  static void _range(
    Map<String, String> errors,
    String key,
    int? value,
    int min,
    int max,
  ) {
    if (value != null && (value < min || value > max)) {
      errors[key] = 'Entre $min et $max.';
    }
  }
}
