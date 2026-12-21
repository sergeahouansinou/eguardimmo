import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_pages.dart';
import '../../../../core/services/api_client.dart';
import '../money_route_names.dart';
import '../services/money_access_service.dart';
import '../viewmodels/money_access_viewmodel.dart';
import '../widgets/money_org_page.dart';
import 'display/rent_display_specs.dart';
import 'models/payment_commands.dart';
import 'models/rent_overview.dart';
import 'models/rent_receipt.dart';
import 'models/rent_rows.dart';
import 'rent_route_names.dart';
import 'screens/installment_detail_screen.dart';
import 'screens/installments_screen.dart';
import 'screens/lease_rent_screen.dart';
import 'screens/payment_detail_screen.dart';
import 'screens/payments_screen.dart';
import 'screens/receipt_detail_screen.dart';
import 'screens/receipts_screen.dart';
import 'screens/record_payment_screen.dart';
import 'screens/rent_overview_screen.dart';
import 'services/rent_read_service.dart';
import 'services/rent_write_service.dart';
import 'viewmodels/installment_detail_viewmodel.dart';
import 'viewmodels/installments_viewmodel.dart';
import 'viewmodels/lease_rent_viewmodel.dart';
import 'viewmodels/payment_detail_viewmodel.dart';
import 'viewmodels/payments_viewmodel.dart';
import 'viewmodels/receipt_detail_viewmodel.dart';
import 'viewmodels/receipts_viewmodel.dart';
import 'viewmodels/record_payment_viewmodel.dart';
import 'viewmodels/rent_overview_viewmodel.dart';

List<SingleChildWidget> _services(String organization) => [
  Provider<RentReadService>(
    create: (c) => RentReadService(c.read<ApiClient>()),
  ),
  Provider<RentWriteService>(
    create: (c) => RentWriteService(c.read<ApiClient>()),
  ),
  ChangeNotifierProvider(
    create: (c) => MoneyAccessViewModel(
      MoneyAccessService(c.read<ApiClient>()),
      organization,
    )..load(),
  ),
];

typedef MoneyPageWrapper = Widget Function({
  required List<SingleChildWidget> Function(
    BuildContext context,
    String organization,
  )
  providers,
  required Widget child,
});

Widget? rentPage(String? name, Object? arguments) =>
    rentPageWith(name, arguments, moneyOrgPage);

Widget? rentPageWith(String? name, Object? arguments, MoneyPageWrapper wrap) {
  Widget page({
    required List<SingleChildWidget> Function(String organization) providers,
    required Widget child,
  }) => wrap(
    providers: (context, organization) => [
      ..._services(organization),
      ...providers(organization),
    ],
    child: child,
  );
  return switch (name) {
    MoneyRoutes.rentOverview => page(
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) =>
              RentOverviewViewModel(c.read<RentReadService>(), organization)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<OverviewRow>(overviewDisplay)..load(),
        ),
      ],
      child: const RentOverviewScreen(),
    ),
    MoneyRoutes.installments => page(
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) => InstallmentsViewModel(
            c.read<RentReadService>(),
            c.read<RentWriteService>(),
            organization,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<InstallmentRow>(installmentsDisplay)
                ..load(),
        ),
      ],
      child: const InstallmentsScreen(),
    ),
    MoneyRoutes.payments => page(
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) =>
              PaymentsViewModel(c.read<RentReadService>(), organization)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<PaymentRow>(paymentsDisplay)..load(),
        ),
      ],
      child: const PaymentsScreen(),
    ),
    MoneyRoutes.receipts => page(
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) => ReceiptsViewModel(
            c.read<RentReadService>(),
            c.read<RentWriteService>(),
            organization,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<RentReceipt>(receiptsDisplay)..load(),
        ),
      ],
      child: const ReceiptsScreen(),
    ),
    RentRoutes.installment => resourcePage(
      arguments,
      (id) => page(
        providers: (organization) => [
          ChangeNotifierProvider(
            key: ValueKey(id),
            create: (c) => InstallmentDetailViewModel(
              c.read<RentReadService>(),
              c.read<RentWriteService>(),
              organization,
              id,
            )..load(),
          ),
        ],
        child: const InstallmentDetailScreen(),
      ),
    ),
    RentRoutes.payment => resourcePage(
      arguments,
      (id) => page(
        providers: (organization) => [
          ChangeNotifierProvider(
            key: ValueKey(id),
            create: (c) => PaymentDetailViewModel(
              c.read<RentReadService>(),
              c.read<RentWriteService>(),
              organization,
              id,
            )..load(),
          ),
        ],
        child: const PaymentDetailScreen(),
      ),
    ),
    RentRoutes.receipt => resourcePage(
      arguments,
      (id) => page(
        providers: (organization) => [
          ChangeNotifierProvider(
            key: ValueKey(id),
            create: (c) => ReceiptDetailViewModel(
              c.read<RentReadService>(),
              organization,
              id,
            )..load(),
          ),
        ],
        child: const ReceiptDetailScreen(),
      ),
    ),
    RentRoutes.lease => resourcePage(
      arguments,
      (id) => page(
        providers: (organization) => [
          ChangeNotifierProvider(
            key: ValueKey(id),
            create: (c) => LeaseRentViewModel(
              c.read<RentReadService>(),
              c.read<RentWriteService>(),
              organization,
              id,
            )..load(),
          ),
        ],
        child: const LeaseRentScreen(),
      ),
    ),
    RentRoutes.newPayment => page(
      providers: (organization) {
        final target = arguments is PaymentTarget ? arguments : null;
        return [
          ChangeNotifierProvider(
            create: (c) {
              final viewModel = RecordPaymentViewModel(
                c.read<RentReadService>(),
                c.read<RentWriteService>(),
                organization,
                leaseId: target?.leaseId,
              );
              if (target != null) viewModel.load();
              return viewModel;
            },
          ),
        ];
      },
      child: RecordPaymentScreen(
        target: arguments is PaymentTarget ? arguments : null,
      ),
    ),
    _ => null,
  };
}

const Map<String, String> rentParents = {
  MoneyRoutes.rentOverview: RouteName.agencyMoneyHome,
  MoneyRoutes.installments: RouteName.agencyMoneyHome,
  MoneyRoutes.payments: RouteName.agencyMoneyHome,
  MoneyRoutes.receipts: RouteName.agencyMoneyHome,
  RentRoutes.installment: MoneyRoutes.installments,
  RentRoutes.payment: MoneyRoutes.payments,
  RentRoutes.newPayment: MoneyRoutes.payments,
  RentRoutes.receipt: MoneyRoutes.receipts,
  RentRoutes.lease: MoneyRoutes.rentOverview,
};
