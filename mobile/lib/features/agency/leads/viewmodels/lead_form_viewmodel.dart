import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../visits/listings/models/listing_enums.dart';
import '../../visits/listings/services/listings_service.dart';
import '../models/agency_lead.dart';
import '../models/lead_form_values.dart';
import '../models/lead_listing_option.dart';
import '../services/agency_leads_service.dart';

class LeadFormViewModel(
  final AgencyLeadsService _service,
  final ListingsService _listings,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<LeadListingOption>>
    with IdempotentWrites<List<LeadListingOption>> {
  static const _maxPages = 10;

  AgencyLead? created;

  @override
  Future<List<LeadListingOption>> fetch() async {
    final options = <LeadListingOption>[];
    for (var page = 1; page <= _maxPages; page++) {
      final result = await _listings.overview(
        organization,
        const ListingsQuery(),
        page: page,
      );
      for (final row in result.rows) {
        if (row.listing.status == ListingStatus.archived) continue;
        options.add(
          LeadListingOption(
            id: row.listing.id,
            title: row.listing.name,
            city: row.listing.city?.name,
          ),
        );
      }
      if (!result.hasMore) return options;
    }
    throw const ListTruncatedException();
  }

  Future<WriteResult> submit(LeadFormValues values) {
    if (created != null) return Future.value(const WriteIgnored());
    final body = values.toBody();
    return write(body.toString(), (_) async {
      created = await _service.create(organization, body);
    });
  }
}
