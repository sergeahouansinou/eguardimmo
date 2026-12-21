import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/supplier_detail.dart';
import '../models/supplier_party.dart';
import '../models/supplier_profile.dart';
import '../services/supplier_parties_service.dart';
import '../services/suppliers_service.dart';
import 'parallel_reads.dart';

class SupplierDetailViewModel(
  final SuppliersService _service,
  final SupplierPartiesService _parties,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<SupplierDetail>
    with IdempotentWrites<SupplierDetail> {
  @override
  Future<SupplierDetail> fetch() async {
    final profile = await _service.supplier(organization, id);
    final (terms, contact) = await readBoth(
      _service.tradeTerms(organization),
      _readContact(profile.partyId),
    );
    return SupplierDetail(
      profile: profile,
      terms: terms,
      contact: contact.$1,
      contactError: contact.$2,
    );
  }

  Future<(SupplierContact?, String?)> _readContact(String partyId) async {
    try {
      return (await _parties.party(organization, partyId), null);
    } on ApiException catch (error) {
      if (error.isUnauthorized || error.cancelled) rethrow;
      return (null, error.message);
    }
  }

  Future<WriteResult> changeStatus(SupplierAction action) async {
    final detail = state.dataOrNull;
    if (detail == null) return const WriteIgnored();
    final result = await write('${action.path}|${detail.profile.lockVersion}', (
      _,
    ) async {
      final next = await _service.changeStatus(organization, id, action);
      replaceData(detail.withProfile(next));
    });
    if (result is WriteRefused && result.status == 409) await load();
    return result;
  }
}
