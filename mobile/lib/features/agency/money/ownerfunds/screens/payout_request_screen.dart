import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/commands.dart';
import '../models/payout_request.dart';
import '../viewmodels/payout_requests_viewmodel.dart';
import '../widgets/approve_sheet.dart';
import '../widgets/owner_funds_parts.dart';
import '../widgets/reason_sheet.dart';

class const PayoutRequestScreen({super.key, required final String name})
    extends StatefulWidget {
  @override
  State<PayoutRequestScreen> createState() => _PayoutRequestScreenState();
}

class _PayoutRequestScreenState()
    extends State<PayoutRequestScreen>
    with OwnerFundsWrites<PayoutRequestScreen> {
  Future<void> _approve(
    PayoutRequestViewModel model,
    PayoutAccountRequest request,
  ) async {
    final command = await showAppSheet<ApproveCommand>(
      context,
      builder: (_) => ApproveSheet(bankLast4: request.bankLast4),
    );
    if (command == null || !mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Approuver ce nouveau compte ?',
      message:
          'Les prochains reversements de ${widget.name} iront sur le compte '
          '${command.holderName}, IBAN se terminant par '
          '${command.iban.substring(command.iban.length - 4)}. Un virement mal '
          'dirigé est difficile à récupérer : comparez avec la pièce '
          'justificative.',
      confirmLabel: 'Approuver le compte',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await report(
      () => model.approve(command, reauthRunnerOf(context)),
      'Compte approuvé.',
    );
  }

  Future<void> _reject(PayoutRequestViewModel model) async {
    final reason = await showAppSheet<String>(
      context,
      builder: (_) => const ReasonSheet(
        title: 'Refuser la demande',
        label: 'Motif du refus',
        placeholder: 'Ex. : la pièce justificative est illisible',
      ),
    );
    if (reason == null || !mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Refuser cette demande ?',
      message:
          'Le compte de ${widget.name} reste inchangé. Motif : « $reason ».',
      confirmLabel: 'Refuser la demande',
      keepLabel: 'Revenir',
    );
    if (!confirmed || !mounted) return;
    await report(
      () => model.reject(reason, reauthRunnerOf(context)),
      'Demande refusée.',
    );
  }

  Future<void> _proof(PayoutRequestViewModel model) => showDocumentViewer(
    context,
    title: 'Pièce justificative',
    load: model.proof,
    fileName: 'justificatif-compte.pdf',
  );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PayoutRequestViewModel>();
    final access = ownerFundsAccessOf(context);
    return SubPageScaffold(
      title: 'Demande de compte',
      fallbackRoute: MoneyRoutes.payoutRequests,
      body: AsyncBody<PayoutAccountRequest>(
        state: model.state,
        onRetry: model.load,
        builder: (context, request) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            ?writeErrorBanner,
            InfoCard(
              child: Column(
                children: [
                  KeyValueRow(label: 'Mandant', value: widget.name),
                  KeyValueRow(
                    label: 'Statut',
                    value: request.status.label,
                    tone: request.status.tone,
                  ),
                  KeyValueRow(
                    label: 'Nouveau compte',
                    value: last4Text(request.bankLast4),
                  ),
                  KeyValueRow(
                    label: 'Titulaire',
                    value: request.holderName ?? 'Non précisé',
                  ),
                  KeyValueRow(
                    label: 'Demandée le',
                    value: dayText(request.createdAt),
                  ),
                  if (request.decidedAt != null)
                    KeyValueRow(
                      label: 'Décidée le',
                      value: dayText(request.decidedAt),
                    ),
                  if (request.rejectReason != null)
                    KeyValueRow(
                      label: 'Motif du refus',
                      value: request.rejectReason!,
                      tone: PillTone.danger,
                    ),
                  KeyValueRow(
                    label: 'Pièce justificative',
                    value: request.hasProof ? 'Jointe' : 'Absente',
                    tone: request.hasProof
                        ? PillTone.success
                        : PillTone.warning,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (access.canSensitive)
              ActionRow(
                alignment: WrapAlignment.start,
                children: [
                  if (request.hasProof)
                    TextAction(
                      label: 'Voir la pièce justificative',
                      onPressed: model.busy ? null : () => _proof(model),
                    ),
                  if (request.canDecide) ...[
                    TextAction(
                      label: 'Approuver',
                      onPressed: model.busy
                          ? null
                          : () => _approve(model, request),
                    ),
                    TextAction(
                      label: 'Refuser',
                      destructive: true,
                      onPressed: model.busy ? null : () => _reject(model),
                    ),
                  ],
                ],
              )
            else
              const ReadOnlyNotice(),
          ],
        ),
      ),
    );
  }
}
