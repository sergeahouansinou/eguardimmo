import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/services/api_client.dart';
import '../services/money_access_service.dart';
import '../viewmodels/money_access_viewmodel.dart';
import 'display/owner_funds_display_specs.dart';
import 'models/fee_statement.dart';
import 'models/payout_batch.dart';
import 'models/payout_hold.dart';
import 'models/payout_request.dart';
import 'models/payouts_overview.dart';
import 'models/rows.dart';
import 'models/trust.dart';
import 'screens/batch_screen.dart';
import 'screens/closing_screen.dart';
import 'screens/fee_screen.dart';
import 'screens/fees_screen.dart';
import 'screens/hold_screen.dart';
import 'screens/holds_screen.dart';
import 'screens/mandant_screen.dart';
import 'screens/payout_request_screen.dart';
import 'screens/payout_requests_screen.dart';
import 'screens/payouts_screen.dart';
import 'screens/simulation_screen.dart';
import 'screens/trust_screen.dart';
import 'services/holds_fees_service.dart';
import 'services/owner_funds_reporting_service.dart';
import 'services/payout_request_service.dart';
import 'services/payout_service.dart';
import 'services/trust_service.dart';
import 'viewmodels/batch_viewmodel.dart';
import 'viewmodels/fees_viewmodel.dart';
import 'viewmodels/holds_viewmodel.dart';
import 'viewmodels/lists_viewmodels.dart';
import 'viewmodels/mandant_viewmodel.dart';
import 'viewmodels/payout_requests_viewmodel.dart';
import 'viewmodels/payouts_viewmodel.dart';
import 'viewmodels/trust_viewmodel.dart';

List<SingleChildWidget> _base(String organization) => [
  Provider(create: (c) => PayoutService(c.read<ApiClient>())),
  Provider(create: (c) => OwnerFundsReportingService(c.read<ApiClient>())),
  Provider(create: (c) => HoldsFeesService(c.read<ApiClient>())),
  Provider(create: (c) => TrustService(c.read<ApiClient>())),
  Provider(create: (c) => PayoutRequestService(c.read<ApiClient>())),
  ChangeNotifierProvider(
    create: (c) => MoneyAccessViewModel(
      MoneyAccessService(c.read<ApiClient>()),
      organization,
    )..load(),
  ),
];

typedef OwnerFundsPageWrapper = Widget Function({
  required List<SingleChildWidget> Function(
    BuildContext context,
    String organization,
  )
  providers,
  required Widget child,
});

Widget _page(
  OwnerFundsPageWrapper wrap,
  List<SingleChildWidget> Function(String organization) providers,
  Widget child,
) => wrap(
  providers: (context, organization) => [
    ..._base(organization),
    ...providers(organization),
  ],
  child: child,
);

Widget payoutsPage(OwnerFundsPageWrapper wrap) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) => PayoutsViewModel(
        c.read<PayoutService>(),
        c.read<OwnerFundsReportingService>(),
        org,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => BatchesViewModel(c.read<PayoutService>(), org)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          PayoutHistoryViewModel(c.read<OwnerFundsReportingService>(), org)
            ..load(),
    ),
    ChangeNotifierProvider(
      create: (_) =>
          ListDisplayController<PayoutLine>(payoutLinesDisplay)..load(),
    ),
    ChangeNotifierProvider(
      create: (_) => ListDisplayController<PayoutBatch>(batchesDisplay)..load(),
    ),
    ChangeNotifierProvider(
      create: (_) =>
          ListDisplayController<PayoutHistoryEntry>(historyDisplay)..load(),
    ),
  ],
  const PayoutsScreen(),
);

Widget batchPage(OwnerFundsPageWrapper wrap, String id) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) => BatchViewModel(
        c.read<PayoutService>(),
        c.read<OwnerFundsReportingService>(),
        org,
        id,
      )..load(),
    ),
  ],
  const BatchScreen(),
);

Widget mandantPage(OwnerFundsPageWrapper wrap, String id) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) => MandantViewModel(
        c.read<PayoutService>(),
        c.read<OwnerFundsReportingService>(),
        c.read<HoldsFeesService>(),
        org,
        id,
      )..load(),
    ),
  ],
  const MandantScreen(),
);

Widget holdsPage(OwnerFundsPageWrapper wrap) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) => HoldsViewModel(
        c.read<HoldsFeesService>(),
        c.read<OwnerFundsReportingService>(),
        org,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (_) => ListDisplayController<HoldRow>(holdsDisplay)..load(),
    ),
  ],
  const HoldsScreen(),
);

Widget holdPage(OwnerFundsPageWrapper wrap, PayoutHold hold, String name) =>
    _page(
      wrap,
      (org) => [
        ChangeNotifierProvider(
          create: (c) =>
              HoldViewModel(c.read<HoldsFeesService>(), org, hold)..load(),
        ),
      ],
      HoldScreen(name: name),
    );

Widget feesPage(OwnerFundsPageWrapper wrap) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) => FeesViewModel(
        c.read<HoldsFeesService>(),
        c.read<OwnerFundsReportingService>(),
        org,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (_) => ListDisplayController<FeeRow>(feesDisplay)..load(),
    ),
  ],
  const FeesScreen(),
);

Widget feePage(OwnerFundsPageWrapper wrap, FeeStatement fee, String name) =>
    _page(wrap, (_) => const [], FeeScreen(fee: fee, name: name));

Widget simulationPage(OwnerFundsPageWrapper wrap) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) =>
          FeeSimulationViewModel(c.read<HoldsFeesService>(), org)..load(),
    ),
  ],
  const SimulationScreen(),
);

Widget trustPage(OwnerFundsPageWrapper wrap) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) => TrustViewModel(c.read<TrustService>(), org)..load(),
    ),
    ChangeNotifierProvider(
      create: (_) =>
          ListDisplayController<TrustDeposit>(depositsDisplay)..load(),
    ),
  ],
  const TrustScreen(),
);

Widget closingPage(OwnerFundsPageWrapper wrap) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) => ClosingViewModel(
        c.read<TrustService>(),
        c.read<OwnerFundsReportingService>(),
        org,
      )..load(),
    ),
  ],
  const ClosingScreen(),
);

Widget requestsPage(OwnerFundsPageWrapper wrap) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) => PayoutRequestsViewModel(
        c.read<PayoutRequestService>(),
        c.read<OwnerFundsReportingService>(),
        org,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (_) => ListDisplayController<RequestRow>(requestsDisplay)..load(),
    ),
  ],
  const PayoutRequestsScreen(),
);

Widget requestPage(
  OwnerFundsPageWrapper wrap,
  PayoutAccountRequest request,
  String name,
) => _page(
  wrap,
  (org) => [
    ChangeNotifierProvider(
      create: (c) =>
          PayoutRequestViewModel(c.read<PayoutRequestService>(), org, request)
            ..load(),
    ),
  ],
  PayoutRequestScreen(name: name),
);
