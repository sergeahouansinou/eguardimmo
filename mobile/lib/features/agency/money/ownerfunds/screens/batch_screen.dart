import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/batch_context.dart';
import '../models/payout_batch.dart';
import '../viewmodels/batch_viewmodel.dart';
import '../widgets/batch_flows.dart';
import '../widgets/batch_item_sheet.dart';
import '../widgets/owner_funds_parts.dart';

class const BatchScreen({super.key}) extends StatefulWidget {
  @override
  State<BatchScreen> createState() => _BatchScreenState();
}

class _BatchScreenState()
    extends State<BatchScreen>
    with OwnerFundsWrites<BatchScreen> {
  BatchFlows _flows(BatchViewModel model) =>
      BatchFlows(model, reauthRunnerOf(context), report, DateTime.now);

  Future<void> _openItem(
    BatchViewModel model,
    BatchView view,
    PayoutItem item,
  ) async {
    final access = ownerFundsAccessOf(context, listen: false);
    final name = view.nameOf(item);
    final action = await showAppSheet<ItemAction>(
      context,
      builder: (_) => BatchItemSheet(
        item: item,
        name: name,
        batchStatus: view.batch.status,
        canPrepare: access.canPrepare,
        canSensitive: access.canSensitive,
      ),
    );
    if (action == null || !mounted) return;
    final flows = _flows(model);
    switch (action) {
      case ItemAction.include:
        await flows.toggle(context, item, name, include: true);
      case ItemAction.exclude:
        await flows.toggle(context, item, name, include: false);
      case ItemAction.execute:
        await flows.execute(context, item, name);
      case ItemAction.fail:
        await flows.fail(context, item, name);
      case ItemAction.returned:
        await flows.returned(context, item, name);
    }
  }

  Future<void> _export(BatchViewModel model, PayoutBatch batch) => report(
    () => model.export(
      reauthRunnerOf(context),
      (file) => shareDownloaded(
        context,
        file,
        fileName: '${batch.number ?? 'lot'}.csv',
        mimeType: 'text/csv',
      ),
    ),
    'Export du lot prêt à partager.',
  );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<BatchViewModel>();
    final access = ownerFundsAccessOf(context);
    final view = model.state.dataOrNull;
    final batch = view?.batch;
    final canValidate =
        batch != null &&
        batch.isDraft &&
        access.canSensitive &&
        (batch.items ?? const <PayoutItem>[]).any((item) => item.isIncluded);
    return SubPageScaffold(
      title: batch?.title ?? 'Lot de reversements',
      fallbackRoute: MoneyRoutes.payouts,
      footer: canValidate
          ? AppButton(
              label: 'Valider le lot',
              expanded: true,
              loading: model.busy,
              onPressed: () => _flows(model).validate(context, batch),
            )
          : null,
      body: AsyncBody<BatchView>(
        state: model.state,
        onRetry: model.load,
        builder: (context, view) => RefreshIndicator(
          onRefresh: model.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              ?writeErrorBanner,
              NamesNotice(notice: view.names.notice),
              _Summary(view: view),
              const SizedBox(height: AppSpacing.xl),
              if (view.context.value case final context?) ...[
                const SectionLabel(title: 'Contrôles'),
                _Controls(context: context),
                const SizedBox(height: AppSpacing.xl),
              ] else
                SecondaryReadNotice(view.context.error, 'Le détail du lot'),
              const SectionLabel(title: 'Virements'),
              _Items(
                view: view,
                onOpen: (item) => _openItem(model, view, item),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (!access.canSensitive)
                const ReadOnlyNotice()
              else
                ActionRow(
                  alignment: WrapAlignment.start,
                  children: [
                    if (view.batch.canExport)
                      TextAction(
                        label: 'Exporter le lot (CSV)',
                        onPressed: model.busy
                            ? null
                            : () => _export(model, view.batch),
                      ),
                    if (view.batch.canCancel)
                      TextAction(
                        label: 'Annuler le lot',
                        destructive: true,
                        onPressed: model.busy
                            ? null
                            : () => _flows(model).cancel(context, view.batch),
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

class const _Summary({required final BatchView view}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final batch = view.batch;
    final detail = view.context.value;
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(
            label: 'Statut',
            value: batch.status.label,
            tone: batch.status.tone,
          ),
          if (detail != null) ...[
            KeyValueRow(
              label: 'Total à reverser',
              value: detail.totalNet.text,
              emphasized: true,
            ),
            if (detail.totalFees != null)
              KeyValueRow(
                label: 'Honoraires réglés',
                value: detail.totalFees!.text,
              ),
            KeyValueRow(
              label: 'Virements prévus le',
              value: dayText(detail.scheduledOn),
            ),
          ],
          KeyValueRow(label: 'Créé le', value: dayText(batch.createdAt)),
          if (batch.validatedAt != null)
            KeyValueRow(label: 'Validé le', value: dayText(batch.validatedAt)),
          if (batch.cancelledAt != null)
            KeyValueRow(
              label: 'Annulé le',
              value:
                  '${dayText(batch.cancelledAt)}'
                  '${batch.cancelReason == null ? '' : ' · ${batch.cancelReason}'}',
            ),
          if (batch.secondApproverRequired)
            const KeyValueRow(
              label: 'Contrôle',
              value: 'Exécution par un second validateur',
              tone: PillTone.info,
            ),
        ],
      ),
    );
  }
}

class const _Controls({required final BatchContext context})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = this.context.controls;
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(
            label: 'Comptes bancaires valides',
            value: '${c.bankOk} sur ${c.bankTotal}',
            tone: c.bankOk == c.bankTotal ? PillTone.success : PillTone.warning,
          ),
          KeyValueRow(
            label: 'Mandats en vigueur',
            value: '${c.mandatesInForce} sur ${c.mandatesTotal}',
            tone: c.mandatesInForce == c.mandatesTotal
                ? PillTone.success
                : PillTone.warning,
          ),
          KeyValueRow(
            label: 'Fonds de tiers',
            value: c.fundsCovered ? 'Couverts' : 'Non couverts',
            tone: toneOfCovered(c.fundsCovered),
          ),
          KeyValueRow(
            label: 'Compte de tiers',
            value: this.context.trustBank.text,
          ),
          KeyValueRow(label: 'Requis', value: this.context.required.text),
          KeyValueRow(label: 'Excédent', value: this.context.surplus.text),
        ],
      ),
    );
  }
}

class const _Items({
  required final BatchView view,
  required final ValueChanged<PayoutItem> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = view.batch.items ?? const <PayoutItem>[];
    if (items.isEmpty) {
      return const InfoCard(child: Text('Ce lot ne contient aucun virement.'));
    }
    return RuledGroup(
      children: [
        for (final item in items)
          RegisterRow(
            title: view.nameOf(item),
            amount: item.net.text,
            subtitle: item.exclusionReason?.label ?? last4Text(item.bankLast4),
            status: StatusPill(
              label: item.status.label,
              tone: item.status.tone,
            ),
            onTap: () => onOpen(item),
          ),
      ],
    );
  }
}
