import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/ledger_refs.dart';
import '../models/sub_account.dart';
import '../services/accounting_service.dart';
import '../viewmodels/party_picker_viewmodel.dart';
import 'ledger_tenant_row.dart';
import 'party_picker_sheet.dart';

/// Choix du locataire du grand livre ; la recherche est faite par le
/// serveur. `party: null` : tous les locataires.
Future<PartyChoice?> showLedgerTenantSheet(
  BuildContext context, {
  required AccountingService service,
  required String organization,
  required String account,
  required String currency,
  required PartyRef? selected,
  required bool tenants,
}) => showAppSheet<PartyChoice>(
  context,
  builder: (_) => _TenantPicker(
    service: service,
    organization: organization,
    account: account,
    currency: currency,
    selected: selected,
    tenants: tenants,
  ),
);

class const _TenantPicker({
  required final AccountingService service,
  required final String organization,
  required final String account,
  required final String currency,
  required final PartyRef? selected,
  required final bool tenants,
}) extends StatefulWidget {
  @override
  State<_TenantPicker> createState() => _TenantPickerState();
}

class _TenantPickerState() extends State<_TenantPicker> {
  final _search = TextEditingController();
  Timer? _debounce;
  late final PartyPickerViewModel _viewModel = PartyPickerViewModel(
    widget.service,
    widget.organization,
    widget.account,
    widget.currency,
  )..load();

  String get _all => widget.tenants ? 'Tous les locataires' : 'Tous les tiers';

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 350), () {
        if (mounted) unawaited(_viewModel.search(_search.text));
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  bool get _showAll {
    final query = _search.text.trim().toLowerCase();
    return query.isEmpty || _all.toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.tenants ? 'Locataire' : 'Tiers',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: widget.tenants
                ? 'Rechercher un locataire…'
                : 'Rechercher un tiers…',
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 320,
          child: AsyncBody<PartyBalancePage>(
            state: _viewModel.state,
            onRetry: _viewModel.load,
            skeleton: SkeletonKind.compact,
            isEmpty: (page) => page.items.isEmpty && !_showAll,
            emptyMessage: widget.tenants
                ? 'Aucun locataire trouvé'
                : 'Aucun tiers trouvé',
            builder: (context, page) => ListView(
              children: [
                RuledGroup(
                  children: [
                    if (_showAll)
                      LedgerTenantRow(
                        name: _all,
                        detail: 'Toute l’agence',
                        selected: widget.selected == null,
                        onTap: () => Navigator.of(context).pop((party: null)),
                      ),
                    for (final item in page.items)
                      LedgerTenantRow(
                        name: item.party.displayName,
                        detail:
                            '${item.balance.text} · ${item.lines} ligne${item.lines > 1 ? 's' : ''}',
                        selected: widget.selected?.id == item.party.id,
                        onTap: () =>
                            Navigator.of(context).pop((party: item.party)),
                      ),
                  ],
                ),
                if (page.hasMore) ...[
                  const SizedBox(height: AppSpacing.md),
                  const InlineMessage(
                    message: 'D’autres tiers existent : précisez le nom pour les afficher.',
                    tone: PillTone.info,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
