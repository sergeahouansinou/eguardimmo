import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../../spaces/widgets/space_thumb.dart';
import '../models/lease_entry.dart';
import '../models/tenant_lease_detail.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../viewmodels/tenant_leases_viewmodels.dart';
import '../widgets/lease_detail_sections.dart';
import '../widgets/lease_row.dart';

/// Écran 189 : « Détails du bien ».
class const LeaseScreen({super.key}) extends StatelessWidget {
  Future<void> _write(BuildContext context, String leaseId) =>
      Navigator.pushNamed<Object?>(
        context,
        RouteName.newConversation,
        arguments: ResourceArgs(leaseId),
      );

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantLeaseDetailViewModel>();
    final installments = context.watch<InstallmentsViewModel>();
    return SpaceDetail(
      title: 'Détails du bien',
      body: AsyncBody<TenantLeaseDetail>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) {
          final lease = detail.lease;
          final entry = LeaseEntry.build([lease], installments.all).first;
          final recent = [
            for (final i in installments.all)
              if (i.lease.id == lease.id) i,
          ]..sort((a, b) => b.periodStart.compareTo(a.periodStart));
          return SpScroll(
            top: 0,
            gap: 12,
            onRefresh: () =>
                Future.wait([viewModel.load(), installments.load()]),
            children: [
              _Hero(entry: entry),
              LeaseQuickActions(
                actions: [
                  LeaseQuickAction(
                    icon: SpIcons.receipt,
                    label: 'Quittances',
                    onTap: () => RouterManager.go(
                      Navigator.of(context),
                      RouteName.tenantRent,
                    ),
                  ),
                  LeaseQuickAction(
                    icon: SpIcons.pay,
                    label: 'Payer',
                    onTap: () => Navigator.pushNamed<Object?>(
                      context,
                      RouteName.tenantPayRent,
                      arguments: ResourceArgs(lease.id),
                    ),
                  ),
                  LeaseQuickAction(
                    icon: SpIcons.incident,
                    label: 'Signaler',
                    tone: StatusTone.warn,
                    onTap: () => Navigator.pushNamed<Object?>(
                      context,
                      RouteName.tenantNewRequest,
                    ),
                  ),
                  LeaseQuickAction(
                    icon: SpIcons.chat,
                    label: 'Écrire',
                    onTap: () => _write(context, lease.id),
                  ),
                ],
              ),
              LeaseBlock(
                title: 'Informations du bail',
                child: KvTable(rows: leaseInfoRows(detail)),
              ),
              if (detail.terms.isNotEmpty)
                LeaseBlock(
                  title: 'Détails financiers',
                  child: KvTable(rows: leaseFinanceRows(detail)),
                ),
              if (recent.isNotEmpty) ...[
                SectionHead(
                  title: 'Échéances',
                  trailing: SpTextButton(
                    label: 'Tout voir',
                    height: 32,
                    onPressed: () => RouterManager.go(
                      Navigator.of(context),
                      RouteName.tenantRent,
                    ),
                  ),
                ),
                RegGroup(
                  children: [
                    for (final i in recent.take(3))
                      LeaseInstallmentRow(
                        installment: i,
                        onTap: () => Navigator.pushNamed<Object?>(
                          context,
                          RouteName.tenantInstallment,
                          arguments: ResourceArgs(i.id),
                        ),
                      ),
                  ],
                ),
              ],
              if (detail.parties.isNotEmpty)
                LeaseBlock(
                  title: 'Locataires et occupants',
                  child: Column(
                    spacing: 10,
                    children: [
                      for (final party in detail.parties)
                        LeasePartyRow(party: party),
                    ],
                  ),
                ),
              LeaseAddressBlock(entry: entry),
              LeaseBlock(
                title: 'Contact de l’agence',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Row(
                      spacing: 12,
                      children: [
                        const SpThumb(size: 40, radius: 10),
                        Expanded(
                          child: Text(lease.agencyName, style: SpText.strong),
                        ),
                      ],
                    ),
                    SpButton(
                      label: 'Écrire',
                      icon: SpIcons.chat,
                      onPressed: () => _write(context, lease.id),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class const _Hero({required final LeaseEntry entry}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unit = entry.lease.mainUnit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        SizedBox(
          height: 190,
          child: LayoutBuilder(
            builder: (context, box) => OverflowBox(
              minWidth: box.maxWidth + 20,
              maxWidth: box.maxWidth + 20,
              child: const SpHero(),
            ),
          ),
        ),
        const SizedBox(height: 0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    entry.title,
                    style: const TextStyle(
                      fontSize: 17,
                      height: 24 / 17,
                      fontWeight: FontWeight.w700,
                      color: HomeColors.text,
                    ),
                  ),
                  Row(
                    spacing: 6,
                    children: [
                      const Icon(
                        SpIcons.building,
                        size: 13,
                        color: HomeColors.muted,
                      ),
                      Expanded(
                        child: Text(
                          '${entry.lease.agencyName} · Bail ${entry.lease.reference}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: SpText.tiny.copyWith(color: HomeColors.text2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            StatusLine(parts: [leaseStatus(entry.lease.phase)]),
          ],
        ),
        if (unit == null) const SizedBox.shrink(),
      ],
    );
  }
}
