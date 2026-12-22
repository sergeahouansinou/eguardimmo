import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../visits/listings/models/listing.dart';
import '../../visits/listings/models/listing_draft.dart';
import '../../visits/listings/services/listings_service.dart';
import '../../visits/listings/viewmodels/listing_errors.dart';
import '../../visits/listings/viewmodels/listing_viewmodel.dart';
import '../../visits/viewmodels/guarded_writes.dart';

/// Capacité d'accueil d'une annonce : envoi de l'annonce complète avec sa
/// version (l'API ne prend pas de champ isolé) puis rechargement.
class ListingCapacityViewModel(
  final ListingsService _service,
  final String organization,
  final ListingViewModel _listing, {
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier with GuardedWrites {
  @override
  AppLogger get logger => _logger;

  static const min = 0;
  static const max = 50;

  @override
  String explain(ApiException error) => ListingErrors.text(error);

  Future<SaveResult<Listing>> setCapacity(int value) async {
    final listing = _listing.state.dataOrNull;
    if (listing == null || value < min || value > max) {
      return const SaveIgnored<Listing>();
    }
    final result = await guarded(
      () => _service.update(
        organization,
        listing.id,
        _draftOf(listing, value == 0 ? null : value),
        lockVersion: listing.lockVersion,
      ),
    );
    if (result is Saved<Listing> ||
        (result is SaveRefused<Listing> && result.status == 409)) {
      await _listing.load();
    }
    return result;
  }

  static ListingDraft _draftOf(Listing listing, int? capacity) => ListingDraft(
    kind: listing.kind,
    category: listing.category,
    cancellationPolicy: listing.cancellationPolicy,
    title: listing.title,
    description: listing.description,
    cityId: listing.cityId,
    neighbourhood: listing.neighbourhood,
    priceMinor: listing.price?.minor,
    depositMinor: listing.deposit?.minor,
    capacity: capacity,
    areaM2: listing.areaM2,
    rooms: listing.rooms,
    amenities: listing.amenities,
    minNights: listing.minNights,
  );
}
