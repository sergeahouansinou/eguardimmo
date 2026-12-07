import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/action_row.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/underline_tabs.dart';
import '../models/installment.dart';
import '../models/tenant_lease_detail.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../viewmodels/tenant_leases_viewmodels.dart';
import '../widgets/lease_card.dart';
import '../widgets/rent_cards.dart';

class const LeaseScreen({super.key}) extends StatefulWidget {
  static const tabs = ['Résumé', 'Finances', 'Échéances', 'Occupants'];

  @override
  State<LeaseScreen> createState() => _LeaseScreenState();
}

class _LeaseScreenState() extends State<LeaseScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantLeaseDetailViewModel>();
    final installments = context.watch<InstallmentsViewModel>();
    return SubPageScaffold(
      title: 'Détails du bien',
      fallbackRoute: RouteName.tenantLeases,
      bottom: UnderlineTabs(
        labels: LeaseScreen.tabs,
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      body: RefreshIndicator(
        onRefresh: () => Future.wait([viewModel.load(), installments.load()]),
        child: AsyncBody<TenantLeaseDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, detail) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              for (final section in switch (_tab) {
                0 => [
                  _Header(
                    detail: detail,
                    hasDue: installments.open.any(
                      (i) => i.lease.id == detail.lease.id,
                    ),
                  ),
                  _Terms(detail: detail),
                ],
                1 => [
                  if (detail.terms.isEmpty)
                    const _Empty('Aucune ligne financière sur ce bail.')
                  else
                    _Finance(detail: detail),
                ],
                2 => [
                  _LeaseInstallments(
                    leaseId: detail.lease.id,
                    installments: installments,
                  ),
                ],
                _ => [
                  if (detail.parties.isNotEmpty) _Parties(detail: detail),
                  if (detail.units.isNotEmpty) _Units(detail: detail),
                ],
              }) ...[section, const SizedBox(height: AppSpacing.section)],
            ],
          ),
        ),
      ),
    );
  }
}

class const _Empty(final String message) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    message,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: context.palette.textMuted),
  );
}

class const _Header({
  required final TenantLeaseDetail detail,
  required final bool hasDue,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lease = detail.lease;
    final unit = lease.mainUnit;
    final muted = theme.textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xxs,
      children: [
        Text(leaseTitle(lease), style: theme.textTheme.titleMedium),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: lease.phase.label,
                style: TextStyle(
                  color: leasePhaseTone(lease.phase).color(context.palette),
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(
                text: ' · ${lease.agencyName} · Bail ${lease.reference}',
              ),
            ],
          ),
          style: muted,
        ),
        if (unit != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  '${unit.details}\n${unit.address.oneLine}',
                  style: muted,
                ),
              ),
              AppIconButton(
                icon: Icons.copy_rounded,
                tooltip: 'Copier l’adresse',
                color: context.palette.link,
                onPressed: () =>
                    _copy(context, unit.address.oneLine, 'Adresse copiée'),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.xs),
        ActionRow(
          children: [
            if (hasDue)
              TextButton(
                onPressed: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.tenantPayRent,
                  arguments: ResourceArgs(lease.id),
                ),
                child: const Text('Payer'),
              ),
            TextButton(
              onPressed: () =>
                  RouterManager.go(Navigator.of(context), RouteName.tenantRent),
              child: const Text('Mes loyers'),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.tenantNewRequest,
              ),
              child: const Text('Signaler'),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.newConversation,
                arguments: ResourceArgs(lease.id),
              ),
              child: const Text('Écrire à l’agence'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _copy(BuildContext context, String text, String done) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
  }
}

class const _Terms({required final TenantLeaseDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lease = detail.lease;
    final notice = detail.notice;
    return SectionCard(
      title: 'Informations du bail',
      children: [
        KeyValueRow(label: 'Début', value: Formatters.dateLong(lease.startsOn)),
        if (lease.endDate case final end?)
          KeyValueRow(label: 'Fin', value: Formatters.dateLong(end)),
        if (detail.durationMonths case final months?)
          KeyValueRow(label: 'Durée', value: '$months mois'),
        KeyValueRow(
          label: 'Reconduction tacite',
          value: detail.tacitRenewal ? 'Oui' : 'Non',
        ),
        if (detail.signedOn case final signed?)
          KeyValueRow(label: 'Signé le', value: Formatters.dateLong(signed)),
        KeyValueRow(label: 'Périodicité', value: detail.periodicityLabel),
        KeyValueRow(
          label: 'Échéance',
          value: 'le ${detail.dueDay} de la période',
        ),
        if (detail.paymentMethodLabel case final method?)
          KeyValueRow(label: 'Mode de paiement', value: method),
        if (notice != null) ...[
          KeyValueRow(
            label: 'Congé reçu le',
            value: Formatters.dateLong(notice.receivedOn),
          ),
          if (notice.departureOn case final departure?)
            KeyValueRow(
              label: 'Départ prévu le',
              value: Formatters.dateLong(departure),
            ),
        ],
      ],
    );
  }
}

class const _Finance({required final TenantLeaseDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final total = detail.periodTotal;
    return SectionCard(
      title: 'Détails financiers',
      children: [
        for (final term in detail.terms)
          KeyValueRow(
            label: term.indexed ? '${term.label} (indexé)' : term.label,
            value: term.amount.text,
          ),
        if (total != null)
          KeyValueRow(
            label: 'Total appelé par période',
            value: total.text,
            emphasized: true,
          ),
      ],
    );
  }
}

class const _LeaseInstallments({
  required final String leaseId,
  required final InstallmentsViewModel installments,
}) extends StatelessWidget {
  static const shown = 3;

  @override
  Widget build(BuildContext context) {
    final mine = installments.all.where((i) => i.lease.id == leaseId).toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    final state = installments.state;
    final shownItems = mine.take(shown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          title: 'Dernières échéances',
          trailing: TextButton(
            onPressed: () =>
                RouterManager.go(Navigator.of(context), RouteName.tenantRent),
            child: const Text('Tout voir'),
          ),
        ),
        if (shownItems.isEmpty)
          RuledItem(
            position: RuledPosition.only,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                state.dataOrNull == null
                    ? (state.isLoading
                          ? 'Chargement des échéances…'
                          : 'Échéances indisponibles pour le moment.')
                    : 'Aucune échéance appelée pour ce bail.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          )
        else
          RuledGroup(
            children: [
              for (final Installment installment in shownItems)
                InstallmentCard(
                  installment: installment,
                  onTap: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.tenantInstallment,
                    arguments: ResourceArgs(installment.id),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class const _Parties({required final TenantLeaseDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Locataires et occupants',
      children: [
        for (final party in detail.parties)
          KeyValueRow(
            label: party.roleLabel,
            value: party.isMe
                ? '${party.displayName} (vous)'
                : party.displayName,
          ),
      ],
    );
  }
}

class const _Units({required final TenantLeaseDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: detail.units.length > 1 ? 'Lots loués' : 'Lot loué',
      children: [
        for (final unit in detail.units)
          KeyValueRow(label: unit.reference, value: unit.details),
      ],
    );
  }
}
