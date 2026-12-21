import 'dart:async';

import 'package:eguardimmo/core/reauth/reauth_guard.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/holds_fees_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/owner_funds_reporting_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/payout_request_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/payout_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/services/trust_service.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/viewmodels/batch_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'owner_funds_fixtures.dart';

Future<void> direct(Future<void> Function() action) => action();

Future<void> declined(Future<void> Function() action) =>
    Future.error(const ReauthDeclined());

final clock = DateTime(2026, 12, 21);

List<RecordedCall> posts(FakeApiClient api) =>
    api.calls.where((c) => c.method == 'POST').toList();

({
  FakeApiClient api,
  PayoutService payouts,
  OwnerFundsReportingService reporting,
  HoldsFeesService holds,
  TrustService trust,
  PayoutRequestService requests,
})
open(OwnerFundsApi server) {
  final api = FakeApiClient(server.call);
  return (
    api: api,
    payouts: PayoutService(api),
    reporting: OwnerFundsReportingService(api),
    holds: HoldsFeesService(api),
    trust: TrustService(api),
    requests: PayoutRequestService(api),
  );
}

BatchViewModel batchModel(OwnerFundsApi server) {
  final s = open(server);
  return BatchViewModel(s.payouts, s.reporting, agencyOrgId, batchId);
}
