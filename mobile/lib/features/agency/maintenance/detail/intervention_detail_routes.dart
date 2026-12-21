import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/routes/route_error_screen.dart';
import '../../../../core/routes/route_pages.dart';
import '../../../../core/services/api_client.dart';
import '../../../profiles/widgets/profile_route_gate.dart';
import '../../screens/intervention_detail_screen.dart';
import '../../services/agency_access_service.dart';
import '../../services/agency_maintenance_service.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../../viewmodels/agency_intervention_viewmodel.dart';
import '../../widgets/agency_gate.dart';
import 'models/quote_args.dart';
import 'screens/intervention_edit_screen.dart';
import 'screens/invoice_form_screen.dart';
import 'screens/quote_compare_screen.dart';
import 'screens/quote_form_screen.dart';
import 'services/document_picker.dart';
import 'services/intervention_work_service.dart';
import 'viewmodels/tax_rates_viewmodel.dart';

Widget? interventionDetailPage(String? name, Object? arguments) =>
    switch (name) {
      RouteName.agencyIntervention => switch (arguments) {
        final ResourceArgs args when args.isValid => _page(
          args.id,
          InterventionDetailScreen(initialTab: args.tab),
        ),
        _ => const RouteErrorScreen(),
      },
      RouteName.agencyInterventionEdit => resourcePage(
        arguments,
        (id) => _page(id, const InterventionEditScreen()),
      ),
      RouteName.agencyInterventionQuoteCompare => resourcePage(
        arguments,
        (id) => _page(id, const QuoteCompareScreen()),
      ),
      RouteName.agencyInterventionInvoiceForm => resourcePage(
        arguments,
        (id) => _page(id, const InvoiceFormScreen(), withTaxRates: true),
      ),
      RouteName.agencyInterventionQuoteForm => switch (arguments) {
        final QuoteFormArgs args when args.isValid => _page(
          args.interventionId,
          QuoteFormScreen(quoteId: args.quoteId),
          withTaxRates: true,
        ),
        final ResourceArgs args when args.isValid => _page(
          args.id,
          const QuoteFormScreen(),
          withTaxRates: true,
        ),
        _ => const RouteErrorScreen(),
      },
      _ => null,
    };

Widget _page(String id, Widget child, {bool withTaxRates = false}) =>
    ProfileRouteGate(
      builder: (_) => AgencyGate(
        builder: (context, organization) => MultiProvider(
          key: ValueKey(organization),
          providers: <SingleChildWidget>[
            Provider<InterventionWorkService>(
              create: (c) => InterventionWorkService(c.read<ApiClient>()),
            ),
            Provider<DocumentPicker>.value(value: DocumentPicker.instance),
            ChangeNotifierProvider(
              key: ValueKey(id),
              create: (c) => AgencyInterventionViewModel(
                c.read<AgencyMaintenanceService>(),
                organization,
                id,
              )..load(),
            ),
            ChangeNotifierProvider(
              create: (c) => AgencyAccessViewModel(
                c.read<AgencyAccessService>(),
                organization,
              )..load(),
            ),
            ChangeNotifierProvider(
              create: (c) => AgencySuppliersViewModel(
                c.read<AgencyMaintenanceService>(),
                organization,
              ),
            ),
            if (withTaxRates)
              ChangeNotifierProvider(
                create: (c) => TaxRatesViewModel(
                  c.read<InterventionWorkService>(),
                  organization,
                )..load(),
              ),
          ],
          child: child,
        ),
      ),
    );
