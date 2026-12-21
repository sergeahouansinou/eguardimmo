import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'display/suppliers_display_spec.dart';
import 'models/supplier_directory.dart';
import 'models/supplier_profile.dart';
import 'screens/supplier_detail_screen.dart';
import 'screens/supplier_form_screen.dart';
import 'screens/suppliers_screen.dart';
import 'services/document_file_picker.dart';
import 'services/supplier_documents_service.dart';
import 'services/supplier_parties_service.dart';
import 'services/suppliers_service.dart';
import 'viewmodels/party_search_viewmodel.dart';
import 'viewmodels/supplier_detail_viewmodel.dart';
import 'viewmodels/supplier_form_viewmodel.dart';
import 'viewmodels/suppliers_viewmodel.dart';

Widget _page({
  required List<SingleChildWidget> Function(String organization) providers,
  required Widget child,
  Key? key,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey((organization, key)),
      providers: [
        Provider(create: (c) => SuppliersService(c.read<ApiClient>())),
        Provider(create: (c) => SupplierPartiesService(c.read<ApiClient>())),
        Provider(create: (c) => SupplierDocumentsService(c.read<ApiClient>())),
        Provider(create: (_) => const DocumentFilePicker()),
        ...providers(organization),
      ],
      child: child,
    ),
  ),
);

SingleChildWidget _access(String organization) => ChangeNotifierProvider(
  create: (c) =>
      AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
        ..load(),
);

Widget? suppliersPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencySuppliers => _page(
    providers: (organization) => [
      _access(organization),
      ChangeNotifierProvider(
        create: (c) =>
            SuppliersViewModel(c.read<SuppliersService>(), organization)
              ..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<SupplierRow>(suppliersDisplay)..load(),
      ),
    ],
    child: const SuppliersScreen(),
  ),
  RouteName.agencySupplier => resourcePage(
    arguments,
    (id) => _page(
      key: ValueKey(id),
      providers: (organization) => [
        _access(organization),
        ChangeNotifierProvider(
          create: (c) => SupplierDetailViewModel(
            c.read<SuppliersService>(),
            c.read<SupplierPartiesService>(),
            organization,
            id,
          )..load(),
        ),
      ],
      child: const SupplierDetailScreen(),
    ),
  ),
  RouteName.agencySupplierForm => switch (arguments) {
    null => _form(null),
    ItemArgs<SupplierProfile>(:final item) => _form(item),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

Widget _form(SupplierProfile? editing) => _page(
  key: ValueKey(editing?.id),
  providers: (organization) => [
    ChangeNotifierProvider(
      create: (c) => SupplierFormViewModel(
        c.read<SuppliersService>(),
        c.read<SupplierPartiesService>(),
        organization,
        editing: editing,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          PartySearchViewModel(c.read<SupplierPartiesService>(), organization),
    ),
  ],
  child: SupplierFormScreen(editing: editing),
);
