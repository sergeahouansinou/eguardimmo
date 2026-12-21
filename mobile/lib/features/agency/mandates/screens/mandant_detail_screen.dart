import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/mandant.dart';
import '../viewmodels/mandants_viewmodels.dart';
import '../widgets/mandant_statement_sheet.dart';
import '../widgets/mandate_cards.dart';

class const MandantDetailScreen({super.key, required final String organization})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MandantViewModel>();
    return SubPageScaffold(
      title: 'Mandant',
      fallbackRoute: RouteName.agencyMandants,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<MandantOverview>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, overview) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: [
                  _Identity(overview: overview),
                  _Mandates(overview: overview),
                  _Payouts(overview: overview),
                  AppButton(
                    label: 'Relevé du compte mandant',
                    style: AppButtonStyle.outline,
                    expanded: true,
                    onPressed: () => showMandantStatement(
                      context,
                      organization: organization,
                      mandantId: overview.mandant.id,
                    ),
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

class const _Identity({required final MandantOverview overview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mandant = overview.mandant;
    return SectionCard(
      title: mandant.displayName,
      children: [
        KeyValueRow(label: 'Nature', value: mandant.typeText),
        if (mandant.email case final email?)
          KeyValueRow(label: 'E-mail', value: email),
        if (overview.phone case final phone?)
          KeyValueRow(label: 'Téléphone', value: phone),
        if (overview.address case final address?)
          KeyValueRow(label: 'Adresse', value: address.oneLine),
        if (overview.since case final since?)
          KeyValueRow(
            label: 'Mandant depuis',
            value: Formatters.dateLong(since),
          ),
        KeyValueRow(
          label: 'Compte de reversement',
          value: overview.ibanLast4 == null
              ? 'Non renseigné'
              : 'IBAN se terminant par ${overview.ibanLast4}',
        ),
        KeyValueRow(label: 'Lots en gestion', value: '${overview.unitCount}'),
        if (overview.payable case final payable?)
          KeyValueRow(label: 'À reverser', value: payable.text),
        KeyValueRow(
          label: 'Impayés des locataires',
          value: overview.overdue.text,
          tone: overview.overdue.isZero ? null : PillTone.danger,
        ),
      ],
    );
  }
}

class const _Mandates({required final MandantOverview overview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Mandats',
    children: [
      for (final mandate in overview.mandates)
        RegisterRow(
          title: mandate.reference,
          subtitle: [
            Formatters.dateRange(mandate.startDate, mandate.endDate),
            '${mandate.unitCount} lot${mandate.unitCount > 1 ? 's' : ''}',
            ?mandate.feeText,
          ].join(' · '),
          status: StatusPill(
            label: mandate.state.label,
            tone: mandantTone(mandate.state),
          ),
          onTap: () => Navigator.pushNamed<Object?>(
            context,
            RouteName.agencyMandate,
            arguments: ResourceArgs(mandate.id),
          ),
        ),
    ],
  );
}

class const _Payouts({required final MandantOverview overview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (overview.payouts.isEmpty) {
      return const SectionCard(
        title: 'Reversements',
        children: [
          KeyValueRow(label: 'Historique', value: 'Aucun reversement'),
        ],
      );
    }
    return SectionCard(
      title: 'Reversements',
      children: [
        for (final payout in overview.payouts)
          RegisterRow(
            title: 'Lot ${payout.batchNumber}',
            amount: payout.net.text,
            subtitle: Formatters.dateLong(
              payout.executedOn ?? payout.executionOn,
            ),
            status: StatusPill(label: payoutStatusLabel(payout.status)),
          ),
      ],
    );
  }
}
