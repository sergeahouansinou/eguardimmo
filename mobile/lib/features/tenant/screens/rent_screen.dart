import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_sheet.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/installment.dart';
import '../models/rent_summary.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../viewmodels/tenant_downloads_viewmodel.dart';
import '../widgets/installment_card.dart';
import '../widgets/installment_status.dart';

enum RentFilter(final String label) {
  all('Toutes'),
  due('À payer'),
  late('En retard'),
  partial('Partielles'),
  paid('Payées');

  bool accepts(Installment i) => switch (this) {
    all => true,
    due => i.kind == InstallmentKind.due,
    late => i.kind == InstallmentKind.late,
    partial => i.kind == InstallmentKind.partial,
    paid => i.kind == InstallmentKind.paid,
  };
}

/// Écran 190 : « Mes quittances ».
class const RentScreen({super.key}) extends StatefulWidget {
  @override
  State<RentScreen> createState() => _RentScreenState();
}

class _RentScreenState() extends State<RentScreen> {
  RentFilter _filter = RentFilter.all;

  Future<void> _download(Installment i) async {
    final downloads = context.read<TenantDownloadsViewModel>();
    final receipt = i.receipt;
    if (receipt?.id case final id?) {
      await downloads.receipt(id, receipt!.number);
    } else if (i.notice != null) {
      await downloads.notice(i);
    }
    if (!mounted) return;
    if (downloads.error case final error?) {
      showHomeToast(context, error, warning: true);
    }
  }

  void _menu(Installment i) {
    final parent = context;
    showSpSheet(
      context,
      title: SpDates.monthYear(i.periodStart),
      options: [
        Builder(
          builder: (sheet) => SpSheetOption(
            icon: SpIcons.open,
            label: i.receipt != null
                ? 'Voir la quittance'
                : 'Voir l’appel de loyer',
            onTap: () {
              Navigator.of(sheet).pop();
              Navigator.pushNamed<Object?>(
                parent,
                RouteName.tenantInstallment,
                arguments: ResourceArgs(i.id),
              );
            },
          ),
        ),
        Builder(
          builder: (sheet) => SpSheetOption(
            icon: SpIcons.pay,
            label: 'Voir les paiements',
            onTap: () {
              Navigator.of(sheet).pop();
              Navigator.pushNamed<Object?>(
                parent,
                RouteName.tenantPayments,
                arguments: ResourceArgs(i.id),
              );
            },
          ),
        ),
        if (i.receipt != null || i.notice != null)
          Builder(
            builder: (sheet) => SpSheetOption(
              icon: SpIcons.download,
              label: 'Télécharger',
              onTap: () {
                Navigator.of(sheet).pop();
                _download(i);
              },
            ),
          ),
        if (i.isOpen)
          Builder(
            builder: (sheet) => SpSheetOption(
              icon: SpIcons.pay,
              label: 'Payer en ligne',
              accent: true,
              onTap: () {
                Navigator.of(sheet).pop();
                Navigator.pushNamed<Object?>(
                  parent,
                  RouteName.tenantPayRent,
                  arguments: ResourceArgs(i.lease.id),
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentsViewModel>();
    final all = [...viewModel.all]
      ..sort((a, b) => b.periodStart.compareTo(a.periodStart));
    return SpaceRoot(
      subtitle: 'Espace locataire',
      title: 'Mes quittances',
      titleAction: all.isEmpty
          ? null
          : StatusSelect<RentFilter>(
              neutral: RentFilter.all,
              selected: _filter,
              onSelected: (value) => setState(() => _filter = value),
              options: [
                for (final f in RentFilter.values)
                  StatusOption(
                    value: f,
                    label: f.label,
                    count: all.where(f.accepts).length,
                  ),
              ],
            ),
      body: AsyncBody<List<Installment>>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, _) {
          final shown = all.where(_filter.accepts).toList();
          final summary = RentSummary.of(all);
          final due = viewModel.open.firstOrNull;
          return SpScroll(
            top: 4,
            onRefresh: viewModel.load,
            children: [
              if (all.isEmpty)
                const SpEmpty(
                  icon: SpIcons.receipt,
                  title: 'Aucune quittance',
                  message: 'Aucune échéance appelée pour le moment.',
                )
              else ...[
                if (summary.openCount > 0 && due != null)
                  _DueCard(summary: summary, leaseId: due.lease.id),
                KpiGrid(
                  items: [
                    KpiItem(
                      label: 'Appelé',
                      value: RentSummary.text(summary.called),
                    ),
                    KpiItem(
                      label: 'Payé',
                      value: RentSummary.text(summary.paid),
                      color: HomeColors.accentDark,
                    ),
                  ],
                ),
                if (shown.isEmpty)
                  SpEmpty(
                    icon: SpIcons.receipt,
                    title: 'Aucune quittance dans cette catégorie',
                    message: 'Essayez un autre filtre.',
                    actions: [
                      SpTextButton(
                        label: 'Voir toutes les quittances',
                        icon: SpIcons.close,
                        onPressed: () =>
                            setState(() => _filter = RentFilter.all),
                      ),
                    ],
                  )
                else
                  RegGroup(
                    children: [
                      for (final i in shown)
                        InstallmentCard(
                          installment: i,
                          onOpen: () => Navigator.pushNamed<Object?>(
                            context,
                            RouteName.tenantInstallment,
                            arguments: ResourceArgs(i.id),
                          ),
                          onMore: () => _menu(i),
                        ),
                    ],
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class const _DueCard({
  required final RentSummary summary,
  required final String leaseId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RegGroup(
      children: [
        RegRow(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Reste à payer', style: SpText.tiny),
                    Text(
                      RentSummary.text(summary.outstanding),
                      style: SpText.amount.copyWith(
                        fontSize: 22,
                        height: 28 / 22,
                        color: HomeColors.error,
                      ),
                    ),
                    Text(
                      '${summary.openCount} échéance${summary.openCount > 1 ? 's' : ''} ouverte${summary.openCount > 1 ? 's' : ''}',
                      style: SpText.tiny,
                    ),
                  ],
                ),
              ),
              SpButton(
                label: 'Payer en ligne',
                icon: SpIcons.pay,
                onPressed: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.tenantPayRent,
                  arguments: ResourceArgs(leaseId),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
