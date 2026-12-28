import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/load_state.dart';
import '../../models/agency_entry.dart';
import '../../models/agency_kind.dart';
import '../../models/public_listing.dart';
import '../../services/organization_service.dart';

class AgenciesViewModel(final OrganizationService _service, {super.logger})
    extends AsyncViewModel<List<AgencyEntry>> {
  LoadState<Set<String>> _listed = const Idle();
  Set<String> _hidden = const {};

  LoadState<Set<String>> get listed => _listed;
  Set<String> get hidden => _hidden;

  @override
  Future<List<AgencyEntry>> fetch() => _service.agencies();

  Future<void> loadListings() async {
    final agencies = [
      for (final entry in state.dataOrNull ?? const <AgencyEntry>[])
        if (entry.kind == AgencyKind.agency) entry.id,
    ];
    _listed = const Loading();
    notifySafely();
    try {
      final listings = await Future.wait([
        for (final id in agencies) _service.publicListing(id),
      ]);
      _hidden = {
        for (var i = 0; i < agencies.length; i++)
          if (!listings[i].listed) agencies[i],
      };
      _listed = Loaded({
        for (var i = 0; i < agencies.length; i++)
          if (listings[i].listed) agencies[i],
      });
    } on ApiException catch (error) {
      _listed = Failed(messageFor(error));
    } on Exception catch (error, stack) {
      logger.error('Visibilité illisible', error: error, stack: stack);
      _listed = const Failed(AsyncViewModel.genericFailure);
    }
    notifySafely();
  }

  Future<PublicListing> listing(String organization) =>
      _service.publicListing(organization);

  Future<void> saveListing(String organization, PublicListing listing) async {
    await _service.savePublicListing(organization, listing);
  }
}
