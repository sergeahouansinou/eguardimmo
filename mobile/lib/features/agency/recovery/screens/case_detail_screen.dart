import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../../tenants/services/tenants_service.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/case_commands.dart';
import '../models/case_detail.dart';
import '../models/case_phase.dart';
import '../models/recovery_case.dart';
import '../viewmodels/case_detail_viewmodel.dart';
import '../widgets/act_sheet.dart';
import '../widgets/case_bundle_block.dart';
import '../widgets/case_header_card.dart';
import '../widgets/case_sections.dart';
import '../widgets/close_sheet.dart';
import '../widgets/escalate_sheet.dart';
import '../widgets/framed.dart';
import '../widgets/note_sheet.dart';
import '../widgets/recovery_controls.dart';
import '../widgets/recovery_icons.dart';
import '../widgets/recovery_style.dart';
import '../widgets/transmit_sheet.dart';

/// Dossier de recouvrement : synthèse, actions (escalade, action, clôture),
/// notes, créances, dossier de pièces et historique des actions.
class const CaseDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<CaseDetailScreen> createState() => _CaseDetailScreenState();
}

class _CaseDetailScreenState()
    extends State<CaseDetailScreen>
    with WriteReporting<CaseDetailScreen> {
  Future<void> _escalate(
    CaseDetailViewModel viewModel,
    CaseDetail detail,
  ) async {
    final command = await showAppSheet<EscalateCommand>(
      context,
      builder: (_) => EscalateSheet(phases: detail.phase.escalations),
    );
    if (command == null || !mounted) return;
    await report(
      () => viewModel.escalate(command.phase, command.note),
      'Phase escaladée vers ${command.phase.label}',
    );
  }

  Future<void> _addAct(CaseDetailViewModel viewModel, CaseDetail detail) async {
    final command = await showAppSheet<ActCommand>(
      context,
      builder: (_) => ActSheet(
        today: viewModel.today,
        openedOn: detail.recoveryCase.openedOn,
      ),
    );
    if (command == null || !mounted) return;
    await report(
      () => viewModel.addAct(
        type: command.type,
        day: command.performedOn,
        note: command.note,
        reference: command.reference,
        startPlan: command.startPlan,
      ),
      'Action enregistrée',
    );
  }

  Future<void> _addNote(CaseDetailViewModel viewModel) async {
    final note = await showAppSheet<String>(
      context,
      builder: (_) => const NoteSheet(),
    );
    if (note == null || !mounted) return;
    await report(() => viewModel.addNote(note), 'Note ajoutée');
  }

  Future<void> _close(CaseDetailViewModel viewModel) async {
    final command = await showAppSheet<CloseCommand>(
      context,
      builder: (_) => const CloseSheet(),
    );
    if (command == null || !mounted) return;
    await report(
      () => viewModel.close(command.status, command.reason),
      'Dossier clôturé',
    );
  }

  Future<void> _download(CaseDetailViewModel viewModel, Bundle bundle) {
    final media = context.read<MediaRepository>();
    return showDocumentViewer(
      context,
      title: bundle.number,
      fileName: '${bundle.number}.pdf',
      load: () => media.document(viewModel.bundlePath(bundle)),
    );
  }

  Future<void> _revoke(
    CaseDetailViewModel viewModel,
    Transmission transmission,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Révoquer le lien ?',
      message: 'Le destinataire ne pourra plus ouvrir le dossier de pièces avec ce lien.',
      confirmLabel: 'Révoquer le lien',
    );
    if (!confirmed || !mounted) return;
    await report(() => viewModel.revoke(transmission), 'Lien révoqué');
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
      'Lien sécurisé envoyé à ${command.recipient.name}, valable ${command.validDays} jours',
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CaseDetailViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.recoveryWrite ?? false;
    final detail = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: detail?.recoveryCase.number ?? 'Dossier',
      fallbackRoute: RouteName.agencyRecoveryHome,
      body: AsyncBody<CaseDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) {
          final active = detail.recoveryCase.status.isActive;
          final editable = canWrite && active;
          return RefreshIndicator(
            onRefresh: viewModel.load,
            child: ListView(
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
                CaseHeaderCard(detail: detail),
                if (editable) ...[
                  const SizedBox(height: AppSpacing.md),
                  ActionRow(
                    alignment: WrapAlignment.start,
                    children: [
                      PillAction(
                        label: 'Escalader',
                        icon: RecoveryIcons.escalate,
                        onPressed:
                            detail.phase == CasePhase.litigation ||
                                viewModel.busy
                            ? null
                            : () => _escalate(viewModel, detail),
                      ),
                      PillAction(
                        label: 'Action',
                        icon: RecoveryIcons.action,
                        onPressed: viewModel.busy
                            ? null
                            : () => _addAct(viewModel, detail),
                      ),
                      PillAction(
                        label: 'Clôturer',
                        icon: RecoveryIcons.done,
                        muted: true,
                        onPressed: viewModel.busy
                            ? null
                            : () => _close(viewModel),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                SectionHead(
                  title: 'Notes',
                  trailing: editable
                      ? TextAction(
                          label: 'Ajouter',
                          icon: RecoveryIcons.add,
                          onPressed: viewModel.busy
                              ? null
                              : () => _addNote(viewModel),
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                NotesBlock(notes: detail.notes),
                const SizedBox(height: AppSpacing.sm),
                const SectionHead(title: 'Créances', rule: false),
                const SizedBox(height: AppSpacing.sm),
                ItemsBlock(
                  items: detail.recoveryCase.openItems,
                  today: active ? viewModel.today : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                SectionHead(
                  title: 'Dossier de pièces',
                  trailing: editable
                      ? TextAction(
                          label: 'Générer',
                          icon: RecoveryIcons.add,
                          onPressed: viewModel.busy
                              ? null
                              : () => report(
                                  viewModel.generateBundle,
                                  'Dossier de pièces généré',
                                ),
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (detail.bundles.isEmpty)
                  Text(
                    'Aucun dossier de pièces généré.',
                    style: RecoveryText.muted(context),
                  )
                else
                  for (final bundle in detail.bundles)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: CaseBundleBlock(
                        bundle: bundle,
                        canSend: editable,
                        onDownload: () => _download(viewModel, bundle),
                        onTransmit: () => _transmit(viewModel, bundle),
                        onRevoke: (t) => _revoke(viewModel, t),
                        onResend: (t) =>
                            report(() => viewModel.resend(t), 'Lien renvoyé'),
                      ),
                    ),
                const SizedBox(height: AppSpacing.xs),
                const SectionHead(title: 'Historique des actions'),
                const SizedBox(height: AppSpacing.sm),
                HistoryBlock(acts: detail.history),
              ],
            ),
          );
        },
      ),
    );
  }
}
