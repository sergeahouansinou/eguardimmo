import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/timeline.dart';
import '../models/recovery_case.dart';
import '../models/recovery_enums.dart';
import 'debt_widgets.dart';

class const CaseHeader({
  super.key,
  required final RecoveryCase recoveryCase,
  required final VoidCallback? onOpenDebtor,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = recoveryCase;
    return InfoCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.number,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusPill(label: item.status.label, tone: caseTone(item.status)),
            ],
          ),
          KeyValueRow(
            label: 'Reste dû',
            value: item.outstanding.text,
            emphasized: true,
          ),
          KeyValueRow(
            label: 'Débiteur',
            value: item.debtorName ?? 'Non renseigné',
          ),
          if (item.leaseReference case final reference?)
            KeyValueRow(label: 'Bail', value: reference),
          KeyValueRow(
            label: 'Ouvert le',
            value: Formatters.dateLong(item.openedOn),
          ),
          if (item.closedOn case final closed?)
            KeyValueRow(label: 'Clos le', value: Formatters.dateLong(closed)),
          if (item.statusReason case final reason? when reason.isNotEmpty)
            KeyValueRow(label: 'Motif', value: reason),
          if (onOpenDebtor != null)
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Voir la fiche du locataire',
                style: AppButtonStyle.ghost,
                onPressed: onOpenDebtor,
              ),
            ),
        ],
      ),
    );
  }
}

class const CaseItemsTab({
  super.key,
  required final RecoveryCase recoveryCase,
  required final bool editable,
  required final ValueChanged<CaseItem> onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = recoveryCase.openItems;
    final removed = [
      for (final item in recoveryCase.items)
        if (!item.isOpen) item,
    ];
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: 'Créances du dossier (${items.length})'),
        if (items.isEmpty)
          Text('Aucune créance dans ce dossier.', style: muted)
        else
          RuledColumn(
            children: [
              for (final item in items)
                CompactRow(
                  title: _title(item),
                  subtitle:
                      'Échéance ${Formatters.dateLong(item.dueDate)} · à l’ouverture ${item.amountDueAtInclusion.text}',
                  trailing:
                      (item.outstanding ?? item.amountDueAtInclusion).text,
                  onTap: editable && items.length > 1
                      ? () => onRemove(item)
                      : null,
                ),
            ],
          ),
        if (editable && items.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              'Touchez une créance pour la retirer du dossier.',
              style: muted,
            ),
          ),
        if (removed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          SectionLabel(title: 'Retirées (${removed.length})'),
          RuledColumn(
            children: [
              for (final item in removed)
                CompactRow(
                  title: _title(item),
                  subtitle:
                      'Retirée le ${Formatters.dateLong(item.removedAt!)}',
                ),
            ],
          ),
        ],
      ],
    );
  }

  static String _title(CaseItem item) => item.isInvoice
      ? 'Facture ${item.reference ?? ''}'.trim()
      : item.periodStart == null || item.periodEnd == null
      ? 'Loyer ${Formatters.dateLong(item.dueDate)}'
      : 'Loyer ${Formatters.dateRange(item.periodStart!, item.periodEnd!)}';
}

class const CaseActsTab({super.key, required final List<RecoveryAct> acts})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (acts.isEmpty) {
      return Text(
        'Aucune diligence enregistrée. Notez ici chaque appel, courrier ou visite, '
        'ainsi que les promesses de paiement et les plans d’apurement convenus.',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    return Timeline(
      entries: [
        for (final act in acts)
          TimelineEntry(
            title: act.type.label,
            meta: Formatters.dateLong(act.performedOn),
            body: [?act.reference, ?act.note].join(' — '),
            tone: switch (act.type) {
              ActType.formalNotice || ActType.bailiffAction => PillTone.danger,
              ActType.paymentPlan => PillTone.info,
              ActType.transmission || ActType.revocation => PillTone.neutral,
              _ => PillTone.warning,
            },
            icon: Icons.gavel_rounded,
          ),
      ],
    );
  }
}

class const CaseBundlesTab({
  super.key,
  required final List<Bundle> bundles,
  required final bool editable,
  required final bool active,
  required final ValueChanged<Bundle> onOpen,
  required final ValueChanged<Bundle> onTransmit,
  required final ValueChanged<Transmission> onRevoke,
  required final ValueChanged<Transmission> onResend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted);
    if (bundles.isEmpty) {
      return Text(
        'Aucun dossier PDF généré. Il rassemble les avis, quittances et relances '
        'utiles à un huissier ou à un avocat.',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final bundle in bundles) ...[
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bundle.number,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.dateLong(bundle.generatedOn)} · ${Formatters.fileSize(bundle.sizeBytes)} · ${bundle.totalDue.text}',
                  style: muted,
                ),
                for (final piece in bundle.pieces)
                  Text(
                    '· ${piece.label}${piece.number == null ? '' : ' ${piece.number}'}',
                    style: muted,
                  ),
                const SizedBox(height: AppSpacing.sm),
                ActionRow(
                  alignment: WrapAlignment.start,
                  children: [
                    AppButton(
                      label: 'Ouvrir le PDF',
                      style: AppButtonStyle.outline,
                      onPressed: () => onOpen(bundle),
                    ),
                    if (editable && active)
                      AppButton(
                        label: 'Transmettre',
                        style: AppButtonStyle.outline,
                        onPressed: () => onTransmit(bundle),
                      ),
                  ],
                ),
                for (final transmission in bundle.transmissions) ...[
                  const Divider(height: AppSpacing.lg),
                  Text(
                    transmission.recipientEmail,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    '${transmission.state.label} · expire le ${Formatters.dateLong(transmission.expiresAt)} · ${transmission.downloadCount} téléchargement${transmission.downloadCount > 1 ? 's' : ''}',
                    style: muted,
                  ),
                  if (editable &&
                      transmission.state == TransmissionState.active)
                    ActionRow(
                      alignment: WrapAlignment.start,
                      children: [
                        AppButton(
                          label: 'Renvoyer le lien',
                          style: AppButtonStyle.ghost,
                          onPressed: () => onResend(transmission),
                        ),
                        AppButton(
                          label: 'Révoquer',
                          style: AppButtonStyle.ghost,
                          onPressed: () => onRevoke(transmission),
                        ),
                      ],
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
