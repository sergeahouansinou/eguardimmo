import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../models/trust.dart';
import '../ownerfunds_route_names.dart';
import '../viewmodels/trust_viewmodel.dart';
import '../widgets/hold_tiles.dart';
import '../widgets/owner_funds_parts.dart';
import '../widgets/trust_flows.dart';

class const TrustScreen({super.key}) extends StatefulWidget {
  @override
  State<TrustScreen> createState() => _TrustScreenState();
}

class _TrustScreenState()
    extends State<TrustScreen>
    with OwnerFundsWrites<TrustScreen> {
  TrustFlows _flows(TrustViewModel model, String currency) => TrustFlows(
    model,
    reauthRunnerOf(context),
    report,
    currency,
    DateTime.now,
  );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<TrustViewModel>();
    final access = ownerFundsAccessOf(context);
    final data = model.state.dataOrNull;
    final currency = data?.coverage.trustBank.currency;
    final flows = currency == null ? null : _flows(model, currency);
    return SubPageScaffold(
      title: 'Fonds de tiers',
      fallbackRoute: RouteName.agencyMoneyHome,
      body: DisplayListView<TrustDeposit>(
        controller: context.read<ListDisplayController<TrustDeposit>>(),
        state: model.state.map((d) => d.deposits),
        onRefresh: model.load,
        emptyMessage: 'Aucun apport sur fonds propres enregistré.',
        header: [
          ?writeErrorBanner,
          if (data != null) _Coverage(coverage: data.coverage),
          const SectionLabel(title: 'Opérations'),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              if (access.canSensitive && flows != null) ...[
                TextAction(
                  label: 'Déclarer un apport',
                  onPressed: model.busy ? null : () => flows.deposit(context),
                ),
                TextAction(
                  label: 'Prélever des honoraires',
                  onPressed: model.busy ? null : () => flows.withdraw(context),
                ),
              ],
              TextAction(
                label: 'Clôture mensuelle',
                onPressed: () => Navigator.pushNamed<Object?>(
                  context,
                  OwnerFundsRoutes.closing,
                ),
              ),
            ],
          ),
          if (!access.canSensitive) const ReadOnlyNotice(),
          const SectionLabel(title: 'Apports sur fonds propres'),
        ],
        itemBuilder: (context, deposit, mode) => DepositTile(
          deposit: deposit,
          mode: mode,
          onOpen: () => _open(model, flows, access.canSensitive, deposit),
        ),
      ),
    );
  }

  Future<void> _open(
    TrustViewModel model,
    TrustFlows? flows,
    bool canSensitive,
    TrustDeposit deposit,
  ) async {
    if (!canSensitive || flows == null || !deposit.canConfirm) return;
    await flows.confirm(context, deposit);
  }
}

class const _Coverage({required final TrustCoverage coverage})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: InfoCard(
      child: Column(
        children: [
          KeyValueRow(
            label: 'Couverture',
            value: coverage.covered ? 'Couverte' : 'Insuffisante',
            tone: coverage.covered ? PillTone.success : PillTone.danger,
          ),
          KeyValueRow(label: 'Compte de tiers', value: coverage.trustBank.text),
          KeyValueRow(
            label: 'Dû aux propriétaires',
            value: coverage.ownerPayable.text,
          ),
          KeyValueRow(
            label: 'Reversements en transit',
            value: coverage.payoutsInTransit.text,
          ),
          KeyValueRow(
            label: 'Dépôts de garantie',
            value: coverage.securityDeposits.text,
          ),
          KeyValueRow(
            label: 'Avances locataires',
            value: coverage.tenantAdvances.text,
          ),
          KeyValueRow(label: 'Requis', value: coverage.required.text),
          KeyValueRow(
            label: 'Excédent',
            value: coverage.surplus.text,
            emphasized: true,
          ),
        ],
      ),
    ),
  );
}
