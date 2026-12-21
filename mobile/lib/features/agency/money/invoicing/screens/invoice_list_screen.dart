import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/underline_tabs.dart';
import '../../models/money_access.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../invoicing_route_names.dart';
import '../models/invoice_overview.dart';
import '../models/invoice_query.dart';
import '../models/invoice_row.dart';
import '../viewmodels/invoices_viewmodel.dart';
import '../widgets/invoice_cards.dart';
import '../widgets/invoice_kpis.dart';
import '../widgets/invoice_period_bar.dart';
import '../widgets/lookup_sheets.dart';

/// Factures (statuts, période, recherche côté serveur) ou avoirs : même liste,
/// présentation modifiable, chaque ligne ouvre la fiche de la pièce.
class const InvoiceListScreen({super.key, required final bool creditNotes})
    extends StatefulWidget {
  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState() extends State<InvoiceListScreen> {
  static const _searchDelay = Duration(milliseconds: 400);

  late final ListDisplayController<InvoiceRow> _display = context
      .read<ListDisplayController<InvoiceRow>>();
  Timer? _debounce;
  String _sentQuery = '';

  @override
  void initState() {
    super.initState();
    _display.addListener(_onDisplay);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _display.removeListener(_onDisplay);
    super.dispose();
  }

  void _onDisplay() {
    final query = _display.options.query;
    if (query == _sentQuery) return;
    _debounce?.cancel();
    _debounce = Timer(_searchDelay, () {
      if (!mounted) return;
      _sentQuery = query;
      unawaited(context.read<InvoicesViewModel>().search(query));
    });
  }

  Future<void> _open(InvoiceRow row) async {
    await Navigator.pushNamed<Object?>(
      context,
      row.isCreditNote ? InvoicingRoutes.creditNote : InvoicingRoutes.invoice,
      arguments: ResourceArgs(row.id),
    );
    if (mounted) unawaited(context.read<InvoicesViewModel>().load());
  }

  Future<void> _create() async {
    if (widget.creditNotes) {
      final invoice = await pickCreditableInvoice(context);
      if (invoice == null || !mounted) return;
      await Navigator.pushNamed<Object?>(
        context,
        InvoicingRoutes.creditNoteForm,
        arguments: ResourceArgs(invoice.id),
      );
    } else {
      await Navigator.pushNamed<Object?>(context, InvoicingRoutes.invoiceForm);
    }
    if (mounted) unawaited(context.read<InvoicesViewModel>().load());
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<InvoicesViewModel>();
    final access = context.watch<MoneyAccessViewModel>().state.dataOrNull;
    final creditNotes = widget.creditNotes;
    final canWrite =
        access?.canWrite(
          creditNotes ? MoneyDomain.creditNotes : MoneyDomain.invoices,
        ) ??
        true;
    final overview = model.state.dataOrNull;
    final list = DisplayListView<InvoiceRow>(
      controller: _display,
      state: model.state.map((data) => data.rows),
      onRefresh: model.load,
      emptyMessage: creditNotes
          ? 'Aucun avoir émis pour le moment.'
          : _emptyMessage(model.query),
      noMatchMessage: 'Aucune pièce ne correspond à cette recherche.',
      header: [
        if (overview != null)
          if (creditNotes)
            CreditNoteTotals(overview: overview)
          else
            InvoiceKpis(overview: overview),
      ],
      itemBuilder: (context, row, mode) =>
          InvoiceRowTile(row: row, mode: mode, onTap: () => _open(row)),
    );
    return SubPageScaffold(
      title: creditNotes ? 'Avoirs' : 'Factures',
      fallbackRoute: RouteName.agencyMoneyHome,
      bottom: creditNotes ? null : _tabs(model, overview),
      body: creditNotes
          ? list
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenGutter,
                    AppSpacing.md,
                    AppSpacing.screenGutter,
                    0,
                  ),
                  child: InvoicePeriodBar(
                    period: model.query.period,
                    onChanged: (period) => unawaited(model.setPeriod(period)),
                  ),
                ),
                Expanded(child: list),
              ],
            ),
      footer: canWrite
          ? AppButton(
              label: creditNotes
                  ? 'Nouvel avoir'
                  : 'Nouveau brouillon de facture',
              expanded: true,
              onPressed: _create,
            )
          : null,
    );
  }

  Widget _tabs(InvoicesViewModel model, InvoiceOverview? overview) {
    const scopes = InvoiceScope.invoiceTabs;
    String label(InvoiceScope scope) {
      final tab = scope.tab;
      return overview == null || tab == null
          ? scope.label
          : '${scope.label} ${overview.count(tab)}';
    }

    return UnderlineTabs(
      labels: [for (final scope in scopes) label(scope)],
      selectedIndex: scopes.indexOf(model.query.scope),
      onChanged: (index) => unawaited(model.selectScope(scopes[index])),
    );
  }

  static String _emptyMessage(InvoiceQuery query) =>
      query.scope == InvoiceScope.all &&
          query.search.isEmpty &&
          query.period.isEmpty
      ? 'Aucune facture pour le moment. Créez un brouillon pour commencer.'
      : 'Aucune facture pour cette sélection.';
}
