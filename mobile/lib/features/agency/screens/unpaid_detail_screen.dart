import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/ruled_facts.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/write_reporting.dart';
import '../models/intervention_commands.dart';
import '../models/unpaid_item.dart';
import '../recovery/models/open_case_target.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../viewmodels/agency_viewmodels.dart';
import '../widgets/intervention_forms.dart';
import '../widgets/reminder_footer.dart';
import 'unpaid_screen.dart';

class const UnpaidDetailScreen({super.key, required final UnpaidItem item})
    extends StatefulWidget {
  @override
  State<UnpaidDetailScreen> createState() => _UnpaidDetailScreenState();
}

class _UnpaidDetailScreenState()
    extends State<UnpaidDetailScreen>
    with WriteReporting<UnpaidDetailScreen> {
  Future<void> _remind(UnpaidViewModel viewModel) async {
    final item = widget.item;
    final command = await showAppSheet<ReminderCommand>(
      context,
      builder: (_) => ReminderSheet(today: viewModel.today),
    );
    if (command == null || !mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Enregistrer cette relance ?',
      message:
          '${command.kind.label} du ${Formatters.dateLong(command.performedOn)} pour ${item.partyName ?? 'ce locataire'}, dossier ${item.caseNumber}. '
          'Elle est inscrite au dossier ; aucun message n’est envoyé.',
      confirmLabel: 'Confirmer la relance',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(
        () => viewModel.remind(item, command),
        'Relance enregistrée.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final viewModel = context.watch<UnpaidViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final period = item.periodStart == null || item.periodEnd == null
        ? null
        : Formatters.dateRange(item.periodStart!, item.periodEnd!);
    return SubPageScaffold(
      title: 'Créance',
      fallbackRoute: RouteName.agencyUnpaid,
      footer: ReminderFooter(
        item: item,
        access: access.state,
        busy: viewModel.busy,
        onRemind: () => _remind(viewModel),
        onOpenCase: () => Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyRecoveryOpen,
          arguments: ItemArgs(OpenCaseTarget(item.partyId!, item.leaseId)),
        ).then((_) => viewModel.load()),
        onViewCase: item.caseId == null
            ? null
            : () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyRecoveryCase,
                arguments: ResourceArgs(item.caseId!),
              ),
      ),
      body: RefreshIndicator(
        onRefresh: access.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            if (writeError case final message?) ...[
              InlineMessage(message: message),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(
              item.partyName ?? 'Locataire non renseigné',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            StatusPill(
              label: item.daysOverdue > 0
                  ? '${UnpaidScreen.days(item.daysOverdue)} de retard'
                  : 'Échu aujourd’hui',
              tone: PillTone.danger,
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionLabel(title: 'Créance'),
            RuledFacts(
              children: [
                KeyValueRow(
                  label: 'Reste dû',
                  value: item.outstanding.text,
                  emphasized: true,
                ),
                KeyValueRow(label: 'Montant appelé', value: item.total.text),
                KeyValueRow(label: 'Statut', value: item.status.label),
                KeyValueRow(label: 'Nature', value: item.kind.label),
                if (item.reference case final reference?)
                  KeyValueRow(label: 'Référence', value: reference),
                KeyValueRow(
                  label: 'Échéance',
                  value: Formatters.dateLong(item.dueDate),
                ),
                if (period != null)
                  KeyValueRow(label: 'Période', value: period),
              ],
            ),
            const SizedBox(height: AppSpacing.section),
            const SectionLabel(title: 'Rattachement'),
            RuledFacts(
              children: [
                KeyValueRow(label: 'Bail', value: item.leaseReference),
                KeyValueRow(
                  label: 'Dossier de recouvrement',
                  value: item.caseNumber ?? 'Aucun',
                  tone: item.caseNumber == null ? PillTone.neutral : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
