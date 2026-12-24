import 'dart:async';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../inspections/models/inspection_row.dart';
import '../../inspections/services/agency_inspections_service.dart';
import '../../money/rent/models/lease_balance.dart';
import '../../money/rent/services/rent_read_service.dart';
import '../models/lease_detail.dart';
import '../models/lease_end_context.dart';
import '../models/lease_enums.dart';
import '../models/lease_follow_up.dart';
import '../models/lease_regime.dart';
import '../services/lease_follow_up_service.dart';
import '../services/leases_service.dart';
import 'lease_writes.dart';

class LeaseTerminationViewModel(
  final LeasesService _leases,
  final LeaseFollowUpService _followUp,
  final RentReadService _rent,
  final AgencyInspectionsService _inspections,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<LeaseEndContext> with LeaseWrites<LeaseEndContext> {
  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<LeaseEndContext> fetch() async {
    final lease = await _leases.lease(organization, id);
    final balanceRead = _optional<LeaseBalance>(
      () => _rent.leaseBalance(organization, id),
    )..ignore();
    final inspectionsRead = _optional<List<InspectionRow>>(
      () => _inspections.rows(organization, leaseId: id),
    )..ignore();
    final requestsRead = _optional<List<NoticeRequest>>(
      () => _followUp.noticeRequests(organization, id),
    )..ignore();
    final regimeRead = _optional<Regime?>(() async {
      final unit = lease.summary.mainUnit;
      if (unit == null) return null;
      final all = await _leases.regimes(organization, unit.id);
      return all.where((r) => r.key == lease.summary.regimeKey).firstOrNull;
    })..ignore();
    final balance = await balanceRead;
    final inspections = await inspectionsRead;
    final requests = await requestsRead;
    final regime = await regimeRead;
    return LeaseEndContext(
      lease: lease,
      balance: balance,
      inspections: inspections,
      requests: requests,
      regime: regime,
    );
  }

  Future<T?> _optional<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on ApiException catch (error) {
      if (error.cancelled || error.isUnauthorized) rethrow;
      logger.warning('Lecture complémentaire impossible', error: error);
      return null;
    }
  }

  Future<WriteResult> _act(Future<void> Function(Lease lease) send) async {
    final lease = state.dataOrNull?.lease;
    if (lease == null) return const WriteIgnored();
    final result = await guarded(() => send(lease));
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }

  Future<WriteResult> terminate({
    required DateTime endsOn,
    required String reason,
    NoticeGivenBy? requestedBy,
  }) => _act(
    (lease) => _leases.terminate(
      organization,
      id,
      lockVersion: lease.lockVersion,
      amicable: true,
      endsOn: endsOn,
      reason: reason,
      requestedBy: requestedBy?.key,
    ),
  );

  Future<WriteResult> recordNotice({
    required NoticeGivenBy givenBy,
    required DateTime receivedOn,
    required String reason,
    required bool replace,
    DateTime? departureOn,
  }) => _act(
    (lease) => _leases.notice(
      organization,
      id,
      lockVersion: lease.lockVersion,
      givenBy: givenBy.key,
      receivedOn: receivedOn,
      reason: reason,
      replace: replace,
      departureOn: departureOn,
    ),
  );
}
