import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/installment.dart';
import '../models/lease_entry.dart';
import '../models/tenant_lease_detail.dart';
import 'installment_status.dart';

class const LeaseQuickAction({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final StatusTone tone = StatusTone.info,
}) {}

/// Quatre raccourcis : pastille de 44 px, libellé de 11 px.
class const LeaseQuickActions({
  super.key,
  required final List<LeaseQuickAction> actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const SpCap(text: 'Actions rapides'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            for (final action in actions)
              Expanded(
                child: Semantics(
                  button: true,
                  label: action.label,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: action.onTap,
                    child: Column(
                      spacing: 6,
                      children: [
                        SpIco(
                          icon: action.icon,
                          tone: action.tone,
                          size: 44,
                          radius: 12,
                          glyph: 20,
                        ),
                        Text(
                          action.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            height: 20 / 11,
                            fontWeight: FontWeight.w600,
                            color: HomeColors.text2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class const LeaseBlock({
  super.key,
  required final String title,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        SpCap(text: title),
        child,
      ],
    );
  }
}

List<KvEntry> leaseInfoRows(TenantLeaseDetail detail) {
  final lease = detail.lease;
  final unit = lease.mainUnit;
  return [
    KvEntry('Début du bail', SpDates.full(lease.startsOn)),
    if (lease.endDate case final end?)
      KvEntry('Fin du bail', SpDates.full(end)),
    if (detail.durationMonths case final months?)
      KvEntry(
        'Durée',
        '$months mois${detail.tacitRenewal ? ' · reconduction tacite' : ''}',
      ),
    if (detail.signedOn case final signed?)
      KvEntry('Signé le', SpDates.full(signed)),
    KvEntry('Périodicité', detail.periodicityLabel),
    KvEntry('Paiement le', '${detail.dueDay} de chaque mois'),
    KvEntry('Échéance', detail.billingTimingLabel),
    if (detail.paymentMethodLabel case final method?)
      KvEntry('Mode de paiement', method),
    if (unit != null) KvEntry('Lot', '${unit.typeLabel}${_floor(unit.floor)}'),
  ];
}

String _floor(int? floor) => switch (floor) {
  null => '',
  < 0 => ' · Sous-sol',
  0 => ' · Rez-de-chaussée',
  1 => ' · 1er étage',
  _ => ' · ${floor}e étage',
};

List<KvEntry> leaseFinanceRows(TenantLeaseDetail detail) {
  final rent = detail.termByKey('rent');
  final charges =
      detail.termByKey('charges_provision') ?? detail.termByKey('charges_flat');
  final deposit = detail.termByKey('deposit');
  final total = detail.periodTotal;
  return [
    if (rent != null) KvEntry('Loyer mensuel', rent.text, big: true),
    if (charges != null) KvEntry('Provision pour charges', charges.text),
    if (deposit != null) KvEntry('Dépôt de garantie', deposit.text),
    KvEntry('Indexation du loyer', detail.indexed ? 'Oui' : 'Non'),
    if (total != null) KvEntry('Total appelé chaque mois', total.text),
  ];
}

class const LeaseInstallmentRow({
  super.key,
  required final Installment installment,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final i = installment;
    final sub = switch (i.kind) {
      InstallmentKind.paid =>
        i.receipt == null
            ? 'Payée'
            : 'Quittance ${i.receipt!.number} disponible',
      InstallmentKind.partial || InstallmentKind.late
          when i.remaining != null =>
        'Reste dû ${i.remaining!.text} sur ${i.total.text}',
      _ => 'À payer avant le ${SpDates.dayMonth(i.dueDate)} · ${i.total.text}',
    };
    final tone = switch (i.kind) {
      InstallmentKind.paid => null,
      InstallmentKind.late => StatusTone.error,
      _ => StatusTone.info,
    };
    return RegRow(
      onTap: onTap,
      semanticLabel: 'Échéance ${SpDates.monthYear(i.periodStart)}',
      child: Row(
        spacing: 12,
        children: [
          SpIco(
            icon: SpIcons.receipt,
            tone: tone ?? StatusTone.info,
            size: 24,
            radius: 7,
            glyph: 14,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(SpDates.monthYear(i.periodStart), style: SpText.strong),
                Text(sub, style: SpText.tiny),
              ],
            ),
          ),
          StatusLine(parts: [i.latePart ?? i.statusPart]),
        ],
      ),
    );
  }
}

class const LeasePartyRow({super.key, required final LeaseParty party})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: HomeColors.card,
            shape: BoxShape.circle,
            border: Border.all(
              color: EgBrightness.pick(
                const Color(0xFFBFD8DF),
                EgTokens.darkBorderToggle,
              ),
              width: 1.5,
            ),
          ),
          child: Text(
            initialsOfName(party.displayName),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: HomeColors.accentDark,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                party.displayName,
                style: SpText.row.copyWith(height: 18 / 13),
              ),
              Text(party.roleLabel, style: SpText.tiny),
            ],
          ),
        ),
        if (party.isMe)
          const StatusLine(parts: [StatusPart('Vous', StatusTone.ok)]),
      ],
    );
  }
}

String initialsOfName(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.take(2).map((w) => w[0].toUpperCase()).join();
}

class const LeaseAddressBlock({super.key, required final LeaseEntry entry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final address = entry.lease.mainUnit?.address;
    if (address == null) return const SizedBox.shrink();
    return LeaseBlock(
      title: 'Adresse',
      child: Row(
        spacing: 12,
        children: [
          Icon(SpIcons.pin, size: 20, color: HomeColors.accentDark),
          Expanded(
            child: Text(
              '${address.line1}\n${address.postalCode} ${address.city}',
              style: SpText.row.copyWith(
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: HomeColors.text,
              ),
            ),
          ),
          SpIconButton(
            icon: SpIcons.copy,
            label: 'Copier l’adresse',
            boxed: true,
            size: 15,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: address.oneLine));
              if (context.mounted) showHomeToast(context, 'Adresse copiée');
            },
          ),
        ],
      ),
    );
  }
}

String leasePeriodRange(Installment i) =>
    '${SpDates.full(i.periodStart)} – ${SpDates.full(i.periodEnd)}';

String leaseAmount(int minor, String currency) =>
    Formatters.money(minor, currency: currency);
