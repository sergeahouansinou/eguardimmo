import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../../tenants/services/tenants_service.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/debtor_account.dart';
import '../models/recovery_case.dart';
import '../models/recovery_enums.dart';
import '../services/recovery_service.dart';
import '../viewmodels/recovery_viewmodels.dart';
import '../widgets/case_sheets.dart';
import '../widgets/case_tabs.dart';
import '../widgets/receivable_picker.dart';
import '../widgets/transmit_sheet.dart';

/// Dossier de recouvrement : créances, diligences (appels, promesses, plans,
/// mise en demeure) et dossier PDF transmis à l'huissier.
class const CaseDetailScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  @override
  State<CaseDetailScreen> createState() => _CaseDetailScreenState();
}

class _CaseDetailScreenState()
    extends State<CaseDetailScreen>
    with WriteReporting<CaseDetailScreen> {
  late int _tab = widget.initialTab.clamp(0, 2);

  Future<void> _addAct(CaseDetailViewModel viewModel) async {
    final command = await showAppSheet<ActCommand>(
      context,
      builder: (_) => ActSheet(today: DateTime.now()),
    );
    if (command == null || !mounted) return;
    await report(
      () => viewModel.addAct(
        type: command.type,
        day: command.day,
        note: command.note,
        reference: command.reference,
      ),
      'Diligence enregistrée.',
    );
  }

  Future<void> _changeStatus(
    CaseDetailViewModel viewModel,
    RecoveryCase current,
  ) async {
    final command = await showAppSheet<StatusCommand>(
      context,
      builder: (_) => StatusSheet(current: current.status),
    );
    if (command == null || !mounted) return;
    if (command.status.transitions.isEmpty) {
      final confirmed = await confirmAction(
        context,
        title: 'Passer le dossier en « ${command.status.label} » ?',
        message: 'Le dossier ne pourra plus être modifié ensuite.',
        confirmLabel: 'Confirmer',
        keepLabel: 'Revenir',
        destructive: command.status == CaseStatus.uncollectible,
      );
      if (!confirmed || !mounted) return;
    }
    await report(
      () => viewModel.changeStatus(command.status, command.reason),
      'État du dossier mis à jour.',
    );
  }

  Future<void> _addItems(
    CaseDetailViewModel viewModel,
    RecoveryCase current,
  ) async {
    final List<Receivable> candidates;
    try {
      candidates = await viewModel.candidates(current);
    } on Exception catch (error) {
      if (mounted) setState(() => writeError = error.toString());
      return;
    }
    if (!mounted) return;
    final selection = await showAppSheet<ReceivableSelection>(
      context,
      builder: (_) => AddItemsSheet(receivables: candidates),
    );
    if (selection == null || !mounted) return;
    await report(() => viewModel.addItems(selection), 'Créances ajoutées.');
  }

  Future<void> _removeItem(CaseDetailViewModel viewModel, CaseItem item) async {
    final confirmed = await confirmAction(
      context,
      title: 'Retirer cette créance du dossier ?',
      message: 'Elle reste due par le locataire ; seul le dossier cesse de la suivre.',
      confirmLabel: 'Retirer',
      keepLabel: 'Revenir',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await report(() => viewModel.removeItem(item), 'Créance retirée.');
  }

  Future<void> _openBundle(CaseDetailViewModel viewModel, Bundle bundle) {
    final media = context.read<MediaRepository>();
    return showDocumentViewer(
      context,
      title: bundle.number,
      fileName: '${bundle.number}.pdf',
      load: () => media.document(viewModel.bundlePath(bundle)),
    );
  }

  Future<void> _transmit(CaseDetailViewModel viewModel, Bundle bundle) async {
    final tenants = context.read<TenantsService>();
    final command = await showAppSheet<TransmitCommand>(
      context,
      builder: (_) => TransmitSheet(
        loadBailiffs: () => tenants.bailiffs(viewModel.organization),
        createBailiff: (name, email) => tenants.createBailiff(
          viewModel.organization,
          name: name,
          email: email,
        ),
      ),
    );
    if (command == null || !mounted) return;
    await report(
      () => viewModel.transmit(
        bundle,
        recipientPartyId: command.recipient.id,
        validDays: command.validDays,
      ),
      'Lien envoyé à ${command.recipient.name}.',
    );
  }

  Widget? _footer(
    CaseDetailViewModel viewModel,
    CaseDetail? detail,
    bool canWrite,
  ) {
    if (detail == null || !canWrite || !detail.recoveryCase.status.isActive) {
      return null;
    }
    return switch (_tab) {
      0 => AppButton(
        label: 'Ajouter des créances',
        expanded: true,
        loading: viewModel.busy,
        onPressed: () => _addItems(viewModel, detail.recoveryCase),
      ),
      1 => AppButton(
        label: 'Ajouter une diligence',
        expanded: true,
        loading: viewModel.busy,
        onPressed: () => _addAct(viewModel),
      ),
      _ => AppButton(
        label: 'Générer le dossier PDF',
        expanded: true,
        loading: viewModel.busy,
        onPressed: () async {
          await report(viewModel.generateBundle, 'Dossier PDF généré.');
        },
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CaseDetailViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.recoveryWrite ?? false;
    final detail = viewModel.state.dataOrNull;
    final current = detail?.recoveryCase;
    return SubPageScaffold(
      title: current?.number ?? 'Dossier',
      fallbackRoute: RouteName.agencyRecoveryHome,
      action:
          canWrite && current != null && current.status.transitions.isNotEmpty
          ? TextButton(
              onPressed: viewModel.busy
                  ? null
                  : () => _changeStatus(viewModel, current),
              child: const Text('État'),
            )
          : null,
      bottom: UnderlineTabs(
        labels: const ['Créances', 'Diligences', 'Dossier PDF'],
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      footer: _footer(viewModel, detail, canWrite),
      body: AsyncBody<CaseDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (writeError case final message?) ...[
                InlineMessage(message: message),
                const SizedBox(height: AppSpacing.md),
              ],
              CaseHeader(
                recoveryCase: detail.recoveryCase,
                onOpenDebtor: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyTenant,
                  arguments: ResourceArgs(detail.recoveryCase.debtorId),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              switch (_tab) {
                0 => CaseItemsTab(
                  recoveryCase: detail.recoveryCase,
                  editable: canWrite && detail.recoveryCase.status.isActive,
                  onRemove: (item) => _removeItem(viewModel, item),
                ),
                1 => CaseActsTab(acts: detail.acts),
                _ => CaseBundlesTab(
                  bundles: detail.bundles,
                  editable: canWrite,
                  active: detail.recoveryCase.status.isActive,
                  onOpen: (bundle) => _openBundle(viewModel, bundle),
                  onTransmit: (bundle) => _transmit(viewModel, bundle),
                  onRevoke: (t) =>
                      report(() => viewModel.revoke(t), 'Lien révoqué.'),
                  onResend: (t) =>
                      report(() => viewModel.resend(t), 'Lien renvoyé.'),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}
