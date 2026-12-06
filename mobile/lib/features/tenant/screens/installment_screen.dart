import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/underline_tabs.dart';
import '../models/installment.dart';
import '../viewmodels/installment_detail_viewmodel.dart';
import '../viewmodels/rent_documents_viewmodel.dart';
import '../viewmodels/rent_history_viewmodels.dart';
import '../widgets/installment_payments.dart';
import '../widgets/rent_cards.dart';

class const InstallmentScreen({super.key}) extends StatefulWidget {
  static const tabs = ['Détail', 'Paiements', 'Documents'];

  @override
  State<InstallmentScreen> createState() => _InstallmentScreenState();
}

class _InstallmentScreenState() extends State<InstallmentScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentDetailViewModel>();
    final payments = context.watch<PaymentsViewModel>();
    final installment = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Échéance',
      fallbackRoute: RouteName.tenantRent,
      bottom: UnderlineTabs(
        labels: InstallmentScreen.tabs,
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      footer: installment != null && _PayBar.payable(installment)
          ? _PayBar(installment: installment)
          : null,
      body: RefreshIndicator(
        onRefresh: () => Future.wait([viewModel.load(), payments.load()]),
        child: AsyncBody<Installment>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, installment) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: switch (_tab) {
              0 => [_Detail(installment: installment)],
              1 => [
                InstallmentPayments(
                  installment: installment,
                  payments: payments,
                ),
              ],
              _ => [_Documents(installment: installment)],
            },
          ),
        ),
      ),
    );
  }
}

class const _PayBar({required final Installment installment})
    extends StatelessWidget {
  static bool payable(Installment installment) =>
      installment.isOpen && (installment.outstanding?.minor ?? 1) > 0;

  @override
  Widget build(BuildContext context) {
    final outstanding = installment.outstanding;
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Reste dû', style: theme.textTheme.labelSmall),
              Text(
                (outstanding ?? installment.remaining)?.text ?? '—',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
        AppButton(
          label: outstanding == null ? 'Payer en ligne' : 'Payer le reste',
          onPressed: () => Navigator.pushNamed<Object?>(
            context,
            RouteName.tenantPayRent,
            arguments: ResourceArgs(installment.lease.id),
          ),
        ),
      ],
    );
  }
}

class const _Detail({required final Installment installment})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = installment.remaining;
    final lines = installment.lines ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(installmentTitle(installment), style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xxs),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            StatusPill(
              label: installment.status.label,
              tone: installmentTone(installment),
            ),
            if (installment.isOverdue && installment.isOpen) ...[
              const StatusPill(label: '·', tone: PillTone.danger),
              const StatusPill(label: 'En retard', tone: PillTone.danger),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        SectionCard(
          title: 'Montants',
          children: [
            KeyValueRow(label: 'Loyer', value: installment.rent.text),
            KeyValueRow(label: 'Charges', value: installment.charges.text),
            KeyValueRow(
              label: 'Total',
              value: installment.total.text,
              emphasized: true,
            ),
            if (installment.isOpen)
              KeyValueRow(
                label: 'Reste dû',
                value: remaining?.text ?? 'Non disponible',
                emphasized: true,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        SectionCard(
          title: 'Période',
          children: [
            KeyValueRow(label: 'Bail', value: installment.lease.name),
            KeyValueRow(
              label: 'Du',
              value: Formatters.dateLong(installment.periodStart),
            ),
            KeyValueRow(
              label: 'Au',
              value: Formatters.dateLong(installment.periodEnd),
            ),
            KeyValueRow(
              label: 'Échéance',
              value: Formatters.dateLong(installment.dueDate),
            ),
          ],
        ),
        if (lines.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          SectionCard(
            title: 'Détail',
            children: [
              for (final line in lines)
                KeyValueRow(label: line.label, value: line.amount.text),
            ],
          ),
        ],
      ],
    );
  }
}

class const _Documents({required final Installment installment})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final documents = context.watch<RentDocumentsViewModel>();
    final notice = installment.notice;
    final receipt = installment.receipt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Documents de l’échéance'),
        RuledGroup(
          children: [
            _DocumentRow(
              title: 'Avis d’échéance',
              detail: notice == null
                  ? 'Pas encore émis'
                  : '${notice.number} · ${Formatters.dateLong(notice.issuedOn)}',
              downloadLabel: 'Télécharger l’avis (PDF)',
              busy: documents.busy == 'notice',
              available: notice != null,
              onDownload: documents.busy != null
                  ? null
                  : (origin) => documents.notice(installment, origin: origin),
            ),
            _DocumentRow(
              title: 'Quittance',
              detail: receipt == null
                  ? 'Non émise'
                  : '${receipt.number} · ${Formatters.dateLong(receipt.issuedOn)}',
              downloadLabel: 'Télécharger la quittance (PDF)',
              busy: documents.busy == 'receipt',
              available: receipt?.id != null,
              onDownload: documents.busy != null
                  ? null
                  : (origin) => documents.receipt(receipt!, origin: origin),
            ),
          ],
        ),
        if (documents.error case final error?) ...[
          const SizedBox(height: AppSpacing.sm),
          InlineMessage(message: error),
        ],
      ],
    );
  }
}

class const _DocumentRow({
  required final String title,
  required final String detail,
  required final String downloadLabel,
  required final bool busy,
  required final bool available,
  required final void Function(Rect? origin)? onDownload,
}) extends StatelessWidget {
  static Rect? _origin(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox ? box.localToGlobal(Offset.zero) & box.size : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final download = onDownload;
    return InfoCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.labelLarge),
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: context.palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (busy)
            const SizedBox(
              width: 22,
              height: 28,
              child: Skeleton(
                kind: SkeletonKind.document,
                bare: true,
                label: 'Préparation du PDF',
              ),
            )
          else if (available)
            Builder(
              builder: (context) => Semantics(
                container: true,
                label: downloadLabel,
                button: true,
                excludeSemantics: true,
                child: TextButton(
                  onPressed: download == null
                      ? null
                      : () => download(_origin(context)),
                  child: const Text('PDF'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
