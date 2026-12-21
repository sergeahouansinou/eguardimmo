import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/debtor_account.dart';
import '../viewmodels/recovery_viewmodels.dart';
import '../widgets/receivable_picker.dart';

/// Ouverture d'un dossier : on coche les créances impayées du bail à suivre.
class const OpenCaseScreen({super.key}) extends StatefulWidget {
  @override
  State<OpenCaseScreen> createState() => _OpenCaseScreenState();
}

class _OpenCaseScreenState()
    extends State<OpenCaseScreen>
    with WriteReporting<OpenCaseScreen> {
  Set<String>? _chosen;

  Future<void> _open(OpenCaseViewModel viewModel, DebtorLease lease) async {
    final chosen = _chosen ?? {for (final r in lease.receivables) r.itemId};
    final done = await report(
      () => viewModel.open(selectionOf(lease.receivables, chosen)),
      'Dossier ouvert.',
    );
    final id = viewModel.openedCaseId;
    if (done && id != null && mounted) {
      await Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.agencyRecoveryCase,
        arguments: ResourceArgs(id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OpenCaseViewModel>();
    final lease = viewModel.state.dataOrNull;
    final chosen =
        _chosen ??
        {for (final r in lease?.receivables ?? const <Receivable>[]) r.itemId};
    return SubPageScaffold(
      title: 'Ouvrir un dossier',
      fallbackRoute: RouteName.agencyRecoveryHome,
      footer: lease == null
          ? null
          : AppButton(
              label: 'Ouvrir le dossier',
              expanded: true,
              loading: viewModel.busy,
              onPressed: chosen.isEmpty ? null : () => _open(viewModel, lease),
            ),
      body: AsyncBody<DebtorLease>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, lease) {
          final total = lease.receivables
              .where((r) => chosen.contains(r.itemId))
              .fold<int>(0, (sum, r) => sum + r.outstanding.minor);
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (writeError case final message?) ...[
                InlineMessage(message: message),
                const SizedBox(height: AppSpacing.md),
              ],
              InfoCard(
                child: Column(
                  children: [
                    KeyValueRow(label: 'Locataire', value: lease.row.partyName),
                    KeyValueRow(label: 'Bail', value: lease.row.leaseReference),
                    KeyValueRow(
                      label: 'Reste dû sur le bail',
                      value: lease.row.outstanding.text,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionLabel(title: 'Créances à suivre'),
              ReceivableChecklist(
                receivables: lease.receivables,
                chosen: chosen,
                onChanged: (next) => setState(() => _chosen = next),
              ),
              if (chosen.isNotEmpty)
                KeyValueRow(
                  label: 'Total suivi',
                  value: Formatters.money(
                    total,
                    currency: lease.row.outstanding.currency,
                  ),
                  emphasized: true,
                ),
            ],
          );
        },
      ),
    );
  }
}
