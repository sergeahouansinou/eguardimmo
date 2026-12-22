import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/routes/route_pages.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/services/app_clock.dart';
import '../money_route_names.dart';
import '../services/money_access_service.dart';
import '../viewmodels/money_access_viewmodel.dart';
import '../widgets/money_org_page.dart';
import 'invoicing_route_names.dart';
import 'screens/credit_note_detail_screen.dart';
import 'screens/credit_note_form_screen.dart';
import 'screens/credit_note_list_screen.dart';
import 'screens/invoice_detail_screen.dart';
import 'screens/invoice_form_screen.dart';
import 'screens/invoice_list_screen.dart';
import 'services/invoicing_lookup_service.dart';
import 'services/invoicing_service.dart';
import 'services/invoicing_session.dart';
import 'viewmodels/credit_note_detail_viewmodel.dart';
import 'viewmodels/credit_note_form_viewmodel.dart';
import 'viewmodels/credit_notes_viewmodel.dart';
import 'viewmodels/invoice_detail_viewmodel.dart';
import 'viewmodels/invoice_form_viewmodel.dart';
import 'viewmodels/invoices_viewmodel.dart';

List<SingleChildWidget> _services(String organization) => [
  Provider<InvoicingService>(
    create: (c) => InvoicingService(c.read<ApiClient>()),
  ),
  Provider<InvoicingLookupService>(
    create: (c) => InvoicingLookupService(c.read<ApiClient>()),
  ),
  Provider<InvoicingSession>(
    create: (c) => InvoicingSession(
      organization: organization,
      service: c.read<InvoicingService>(),
      lookup: c.read<InvoicingLookupService>(),
    ),
  ),
  ChangeNotifierProvider(
    create: (c) => MoneyAccessViewModel(
      MoneyAccessService(c.read<ApiClient>()),
      organization,
    )..load(),
  ),
];

Widget _page({
  required List<SingleChildWidget> Function(String organization) providers,
  required Widget child,
}) => moneyOrgPage(
  providers: (context, organization) => [
    ..._services(organization),
    ...providers(organization),
  ],
  child: child,
);

Widget _invoices() => _page(
  providers: (organization) => [
    ChangeNotifierProvider(
      create: (c) =>
          InvoicesViewModel(c.read<InvoicingService>(), organization)..load(),
    ),
  ],
  child: const InvoiceListScreen(),
);

Widget _creditNotes() => _page(
  providers: (organization) => [
    ChangeNotifierProvider(
      create: (c) =>
          CreditNotesViewModel(c.read<InvoicingService>(), organization)
            ..load(),
    ),
  ],
  child: const CreditNoteListScreen(),
);

Widget _creditNote(Object? arguments) => resourcePage(
  arguments,
  (id) => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        key: ValueKey(id),
        create: (c) => CreditNoteDetailViewModel(
          c.read<InvoicingService>(),
          c.read<InvoicingLookupService>(),
          organization,
          id,
        )..load(),
      ),
    ],
    child: const CreditNoteDetailScreen(),
  ),
);

/// Nouvel avoir ; l'identifiant d'une facture, s'il est donné, la présélectionne.
Widget _creditNoteForm(Object? arguments) {
  final invoiceId = arguments is ResourceArgs && arguments.isValid
      ? arguments.id
      : null;
  return _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        key: ValueKey(invoiceId),
        create: (c) =>
            CreditNoteFormViewModel(c.read<InvoicingService>(), organization)
              ..load(),
      ),
    ],
    child: CreditNoteFormScreen(invoiceId: invoiceId),
  );
}

Widget _detail(Object? arguments) => resourcePage(
  arguments,
  (id) => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        key: ValueKey(id),
        create: (c) => InvoiceDetailViewModel(
          c.read<InvoicingService>(),
          c.read<InvoicingLookupService>(),
          organization,
          id,
        )..load(),
      ),
    ],
    child: const InvoiceDetailScreen(),
  ),
);

Widget _invoiceForm(Object? arguments) {
  final draftId = arguments is ResourceArgs && arguments.isValid
      ? arguments.id
      : null;
  return _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        key: ValueKey(draftId),
        create: (c) => InvoiceFormViewModel(
          c.read<InvoicingService>(),
          c.read<InvoicingLookupService>(),
          organization,
          draftId: draftId,
          clock: c.read<AppClock>().now,
        )..load(),
      ),
    ],
    child: const InvoiceFormScreen(),
  );
}

Widget? invoicingPage(String? name, Object? arguments) => switch (name) {
  MoneyRoutes.invoices => _invoices(),
  MoneyRoutes.creditNotes => _creditNotes(),
  InvoicingRoutes.invoice => _detail(arguments),
  InvoicingRoutes.creditNote => _creditNote(arguments),
  InvoicingRoutes.invoiceForm => _invoiceForm(arguments),
  InvoicingRoutes.creditNoteForm => _creditNoteForm(arguments),
  _ => null,
};

const Map<String, String> invoicingParents = {
  InvoicingRoutes.invoice: MoneyRoutes.invoices,
  InvoicingRoutes.invoiceForm: MoneyRoutes.invoices,
  InvoicingRoutes.creditNote: MoneyRoutes.creditNotes,
  InvoicingRoutes.creditNoteForm: MoneyRoutes.creditNotes,
};
