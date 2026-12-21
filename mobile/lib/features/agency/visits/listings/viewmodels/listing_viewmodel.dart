import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../viewmodels/guarded_writes.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import '../services/listings_service.dart';
import 'listing_errors.dart';

class ListingViewModel(
  final ListingsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<Listing> with GuardedWrites {
  @override
  String explain(ApiException error) => ListingErrors.text(error);

  @override
  Future<Listing> fetch() => _service.listing(organization, id);

  Future<SaveResult<void>> publish() => _act(
    (listing) => _service.publish(
      organization,
      listing.id,
      lockVersion: listing.lockVersion,
    ),
  );

  Future<SaveResult<void>> archive() => _act(
    (listing) => _service.archive(
      organization,
      listing.id,
      lockVersion: listing.lockVersion,
    ),
  );

  Future<SaveResult<void>> _act(
    Future<void> Function(Listing listing) send,
  ) async {
    final listing = state.dataOrNull;
    if (listing == null) return const SaveIgnored<void>();
    final result = await guarded(() => send(listing));
    if (result is Saved<void> ||
        (result is SaveRefused<void> &&
            (result.status == 409 ||
                result.code == ListingErrors.incomplete))) {
      await load();
    }
    if (result is SaveRefused<void> &&
        result.code == ListingErrors.incomplete) {
      final missing = state.dataOrNull?.missingForPublication ?? const [];
      if (missing.isNotEmpty) {
        return SaveRefused<void>(
          'Pour publier, renseignez ${MissingField.sentence(missing)}.',
          status: result.status,
          code: result.code,
        );
      }
    }
    return result;
  }
}
