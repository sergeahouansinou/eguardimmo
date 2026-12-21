import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/commands.dart';
import '../models/mandant_payout_detail.dart';
import '../models/payout_hold.dart';
import '../models/payouts_overview.dart';
import '../viewmodels/mandant_viewmodel.dart';
import '../widgets/hold_sheet.dart';
import '../widgets/hold_tiles.dart';
import '../widgets/owner_funds_parts.dart';

class const MandantScreen({super.key}) extends StatefulWidget {
  @override
  State<MandantScreen> createState() => _MandantScreenState();
}

class _MandantScreenState()
    extends State<MandantScreen>
    with OwnerFundsWrites<MandantScreen> {
  Future<void> _place(MandantViewModel model, MandantData data) async {
    final mandant = MandantRef(model.mandantId, data.name ?? 'Mandant');
    final command = await showAppSheet<HoldCommand>(
      context,
      builder: (_) =>
          HoldSheet(currency: data.evaluation.net.currency, mandant: mandant),
    );
    if (command == null || !mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Poser cette retenue ?',
      message:
          '${mandant.name} : ${command.kind.label.toLowerCase()}, motif '
          '« ${command.reason.label} ». Ses reversements sont bloqués ou '
          'réduits tant que la retenue n’est pas levée.',
      confirmLabel: 'Poser la retenue',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await report(() => model.placeHold(command), 'Retenue posée.');
  }

  Future<void> _release(MandantViewModel model, PayoutHold hold) async {
    final confirmed = await confirmAction(
      context,
      title: 'Lever cette retenue ?',
      message:
          '${holdAmountText(hold)} · ${hold.reason.label}. Le solde redevient '
          'reversible au prochain lot.',
      confirmLabel: 'Lever la retenue',
      keepLabel: 'Conserver',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await report(
      () => model.releaseHold(hold, reauthRunnerOf(context)),
      'Retenue levée.',
    );
  }

  Future<void> _report(MandantViewModel model, ManagementReportRef ref) =>
      showDocumentViewer(
        context,
        title: 'Compte rendu de gestion',
        load: () => model.report(ref.id),
        fileName: '${ref.number ?? 'compte-rendu'}.pdf',
      );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<MandantViewModel>();
    final access = ownerFundsAccessOf(context);
    final data = model.state.dataOrNull;
    return SubPageScaffold(
      title: data?.name ?? 'Compte du mandant',
      fallbackRoute: MoneyRoutes.payouts,
      footer: data != null && access.canPrepare
          ? AppButton(
              label: 'Poser une retenue',
              expanded: true,
              loading: model.busy,
              onPressed: () => _place(model, data),
            )
          : null,
      body: AsyncBody<MandantData>(
        state: model.state,
        onRetry: model.load,
        builder: (context, data) => RefreshIndicator(
          onRefresh: model.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              ?writeErrorBanner,
              SecondaryReadNotice(data.detail.error, 'Le détail du mois'),
              _Account(data: data),
              if (data.detail.value case final detail?) ...[
                const SizedBox(height: AppSpacing.xl),
                _Calculation(detail: detail),
                if (detail.report case final ref? when ref.hasPdf) ...[
                  const SizedBox(height: AppSpacing.lg),
                  ActionRow(
                    alignment: WrapAlignment.start,
                    children: [
                      TextAction(
                        label: 'Voir le compte rendu de gestion',
                        onPressed: () => _report(model, ref),
                      ),
                    ],
                  ),
                ],
                if (detail.units.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const SectionLabel(title: 'Lots du mois'),
                  RuledGroup(
                    children: [
                      for (final unit in detail.units)
                        RegisterRow(
                          title: unit.reference,
                          amount: unit.net?.text ?? unit.collected.text,
                          subtitle: [
                            ?unit.propertyName,
                            ...unit.tenants,
                          ].join(' · '),
                        ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel(title: 'Retenues actives'),
              if (data.holds.isEmpty)
                const InfoCard(child: Text('Aucune retenue active.'))
              else
                RuledGroup(
                  children: [
                    for (final hold in data.holds)
                      RegisterRow(
                        title: hold.reason.label,
                        amount: holdAmountText(hold),
                        subtitle: hold.comment,
                        status: access.canSensitive
                            ? StatusPill(
                                label: 'Levée possible',
                                tone: PillTone.warning,
                              )
                            : null,
                        onTap: access.canSensitive
                            ? () => _release(model, hold)
                            : null,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Account({required final MandantData data})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final account = data.evaluation;
    final reason = account.exclusionReason;
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(
            label: 'Net à reverser',
            value: account.net.text,
            emphasized: true,
          ),
          KeyValueRow(
            label: 'État',
            value: reason?.label ?? 'Reversible',
            tone: reason == null ? PillTone.success : PillTone.warning,
          ),
          KeyValueRow(label: 'Solde disponible', value: account.payable.text),
          KeyValueRow(label: 'Déjà en transit', value: account.inTransit.text),
          KeyValueRow(
            label: 'Appelé, non encaissé',
            value: account.calledNotCollected.text,
          ),
          KeyValueRow(label: 'Honoraires dus', value: account.feesDue.text),
          KeyValueRow(
            label: 'Honoraires estimés',
            value: account.feesEstimated.text,
          ),
          KeyValueRow(label: 'Réserve', value: account.reserve.text),
          if (account.fullHold)
            const KeyValueRow(
              label: 'Retenue totale',
              value: 'Active',
              tone: PillTone.danger,
            ),
          KeyValueRow(label: 'Compte', value: last4Text(account.bankLast4)),
        ],
      ),
    );
  }
}

class const _Calculation({required final MandantPayoutDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final calculation = detail.calculation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Calcul du mois'),
        InfoCard(
          child: Column(
            children: [
              KeyValueRow(label: 'Bénéficiaire', value: detail.beneficiary),
              KeyValueRow(
                label: 'Loyers encaissés',
                value: calculation.collected.text,
              ),
              if (calculation.feesNet != null)
                KeyValueRow(
                  label: 'Honoraires HT',
                  value: calculation.feesNet!.text,
                ),
              if (calculation.feesTax != null)
                KeyValueRow(
                  label: 'Taxe sur honoraires',
                  value: calculation.feesTax!.text,
                ),
              KeyValueRow(label: 'Travaux', value: calculation.works.text),
              if (calculation.net != null)
                KeyValueRow(
                  label: 'Net du mois',
                  value: calculation.net!.text,
                  emphasized: true,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
