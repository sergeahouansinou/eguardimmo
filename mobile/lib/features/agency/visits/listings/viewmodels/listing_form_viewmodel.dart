import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../viewmodels/guarded_writes.dart';
import '../models/city_option.dart';
import '../models/listing.dart';
import '../models/listing_draft.dart';
import '../services/listings_service.dart';
import 'listing_errors.dart';

class ListingFormViewModel(
  final ListingsService _service,
  final String organization, {
  final Listing? listing,
  super.logger,
}) extends AsyncViewModel<String> with GuardedWrites {
  bool get isEdit => listing != null;

  @override
  String explain(ApiException error) => ListingErrors.text(error);

  @override
  Future<String> fetch() async =>
      listing?.price?.currency ?? await _service.currency(organization);

  Future<List<CityOption>> searchCities(String query) => query.trim().length < 2
      ? Future.value(const [])
      : _service.cities(organization, query);

  Future<SaveResult<Listing>> save(ListingDraft draft) => guarded(() {
    final current = listing;
    return current == null
        ? _service.create(organization, draft)
        : _service.update(
            organization,
            current.id,
            draft,
            lockVersion: current.lockVersion,
          );
  });
}
