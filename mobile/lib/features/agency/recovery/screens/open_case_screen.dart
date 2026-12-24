import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/debtor_account.dart';
import '../viewmodels/new_case_viewmodel.dart';
import '../viewmodels/tenant_search_viewmodel.dart';
import '../widgets/debt_check_row.dart';
import '../widgets/field_set.dart';
import '../widgets/framed.dart';
import '../widgets/recovery_icons.dart';
import '../widgets/recovery_style.dart';
import '../widgets/tenant_picker.dart';

/// Nouveau dossier : 1. choix du locataire, 2. créances impayées à suivre,
/// puis récapitulatif et ouverture.
class const OpenCaseScreen({super.key}) extends StatefulWidget {
  @override
  State<OpenCaseScreen> createState() => _OpenCaseScreenState();
}

class _OpenCaseScreenState()
    extends State<OpenCaseScreen>
    with WriteReporting<OpenCaseScreen> {
  Future<void> _open(NewCaseViewModel viewModel) async {
    final total = viewModel.total;
    final done = await report(
      viewModel.open,
      total == null ? 'Dossier ouvert' : 'Dossier ouvert · ${total.text}',
    );
    final id = viewModel.opened?.id;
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
    final viewModel = context.watch<NewCaseViewModel>();
    final search = context.read<TenantSearchViewModel>();
    final selection = viewModel.selection;
    return SubPageScaffold(
      title: 'Nouveau dossier',
      fallbackRoute: RouteName.agencyRecoveryHome,
      footer: selection.isEmpty
          ? null
          : AppButton(
              label: 'Ouvrir le dossier',
              expanded: true,
              loading: viewModel.busy,
              onPressed: viewModel.busy ? null : () => _open(viewModel),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenGutter,
          AppSpacing.xs,
          AppSpacing.screenGutter,
          AppSpacing.screenGutter,
        ),
        children: [
          if (writeError case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          const SectionHead(title: '1. Locataire', rule: false),
          const SizedBox(height: AppSpacing.sm),
          TenantPicker(
            search: search,
            chosenName: viewModel.partyName,
            onPick: (party) => viewModel.selectTenant(party.id, party.name),
            onClear: viewModel.clearTenant,
          ),
          const SizedBox(height: AppSpacing.md),
          const SectionHead(title: '2. Créances impayées', rule: false),
          const SizedBox(height: AppSpacing.sm),
          _Debts(viewModel: viewModel),
          if (selection.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _Recap(viewModel: viewModel),
          ],
        ],
      ),
    );
  }
}

class const _Debts({required final NewCaseViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
    if (!viewModel.hasTenant) {
      return Text(
        'Sélectionnez d’abord un locataire',
        style: RecoveryText.muted(context),
      );
    }
    final account = state.dataOrNull;
    if (account == null) {
      return switch (state) {
        Failed<DebtorAccount?>(:final message) => RefreshFailureBanner(
          message: message,
          onRetry: viewModel.load,
          padding: EdgeInsets.zero,
        ),
        _ => const SizedBox(
          height: 120,
          child: Skeleton(kind: SkeletonKind.compact),
        ),
      };
    }
    final debts = viewModel.debts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (state case Failed<DebtorAccount?>(:final message))
          RefreshFailureBanner(
            message: message,
            onRetry: viewModel.load,
            padding: EdgeInsets.zero,
          ),
        if (debts.isEmpty)
          const EmptyPanel(
            title: 'Aucune créance impayée',
            message: 'Ce locataire est à jour de ses échéances.',
          )
        else
          FramedRows(
            children: [
              for (final debt in debts)
                DebtCheckRow(
                  debt: debt,
                  checked: viewModel.isChosen(debt),
                  locked: viewModel.isLocked(debt),
                  showLease: viewModel.severalLeases,
                  onToggle: () => viewModel.toggle(debt),
                ),
            ],
          ),
        if (viewModel.missingChoice)
          const FieldError(message: 'Choisissez au moins une créance.'),
      ],
    );
  }
}

class const _Recap({required final NewCaseViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final count = viewModel.selection.length;
    final total = viewModel.total;
    return FramedBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          _Line(
            label: 'Créances retenues',
            value: plural(count, 'créance', 'créances'),
          ),
          _Line(
            label: 'Montant du dossier',
            value: total?.text ?? '—',
            large: true,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(RecoveryIcons.info, size: 14, color: p.textSubtle),
              ),
              Expanded(
                child: Text(
                  'Une créance ne peut appartenir qu’à un seul dossier. '
                  'La phase initiale est « Amiable ».',
                  style: RecoveryText.faint(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class const _Line({
  required final String label,
  required final String value,
  final bool large = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Text(label, style: RecoveryText.muted(context)),
          Text(
            value,
            style: RecoveryText.figures(
              (large
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.titleSmall)!
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
