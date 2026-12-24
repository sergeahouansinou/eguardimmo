import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../housekeeping/services/housekeeping_lookup_service.dart';
import '../maintenance/services/maintenance_catalog_service.dart';
import '../services/agency_access_service.dart';
import '../suppliers/models/supplier_profile.dart';
import '../suppliers/services/document_file_picker.dart';
import '../suppliers/services/suppliers_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'contracts_route_names.dart';
import 'models/supplier_contract.dart';
import 'screens/contract_form_screen.dart';
import 'screens/contract_screen.dart';
import 'services/contracts_service.dart';
import 'viewmodels/contract_detail_viewmodel.dart';
import 'viewmodels/contract_form_viewmodel.dart';

Widget? contractsPage(String? name, Object? arguments) => switch (name) {
  ContractRoutes.detail => resourcePage(
    arguments,
    (id) => _page(
      key: ValueKey(id),
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) => ContractDetailViewModel(
            c.read<ContractsService>(),
            organization,
            id,
          )..load(),
        ),
      ],
      child: const ContractScreen(),
    ),
  ),
  ContractRoutes.form => switch (arguments) {
    null => _form(null, null),
    ItemArgs<SupplierProfile>(:final item) => _form(null, item),
    ItemArgs<SupplierContract>(:final item) => _form(item, null),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

Widget _form(SupplierContract? editing, SupplierProfile? supplier) => _page(
  key: ValueKey((editing?.id, supplier?.id)),
  providers: (organization) => [
    ChangeNotifierProvider(
      create: (c) => ContractFormViewModel(
        c.read<ContractsService>(),
        c.read<SuppliersService>(),
        c.read<HousekeepingLookupService>(),
        c.read<MaintenanceCatalogService>(),
        organization,
        editing: editing,
        presetSupplier: supplier,
      )..load(),
    ),
  ],
  child: ContractFormScreen(editing: editing),
);

Widget _page({
  required List<SingleChildWidget> Function(String organization) providers,
  required Widget child,
  Key? key,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey((organization, key)),
      providers: [
        Provider(create: (c) => ContractsService(c.read<ApiClient>())),
        Provider(create: (c) => SuppliersService(c.read<ApiClient>())),
        Provider(create: (c) => HousekeepingLookupService(c.read<ApiClient>())),
        Provider(create: (c) => MaintenanceCatalogService(c.read<ApiClient>())),
        Provider(create: (_) => const DocumentFilePicker()),
        ChangeNotifierProvider(
          create: (c) =>
              AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
                ..load(),
        ),
        ...providers(organization),
      ],
      child: child,
    ),
  ),
);
