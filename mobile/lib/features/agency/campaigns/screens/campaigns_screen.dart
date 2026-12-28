import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../forms/select_field.dart';
import '../models/campaign.dart';
import '../models/campaign_codes.dart';
import '../models/campaign_list.dart';
import '../viewmodels/campaigns_viewmodel.dart';
import '../widgets/campaign_stats_summary.dart';
import '../widgets/campaign_status_pill.dart';

class const CampaignsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CampaignsViewModel>();
    return SubPageScaffold(
      title: 'Diffusions',
      fallbackRoute: RouteName.agencyMenu,
      footer: viewModel.state.dataOrNull == null
          ? null
          : AppButton(
              label: 'Nouvelle diffusion',
              expanded: true,
              onPressed: () => _compose(context, viewModel),
            ),
      body: viewModel.roleForbidden
          ? const StateMessage(
              icon: Icons.lock_outline_rounded,
              title: 'Accès réservé',
              message: CampaignCodes.roleForbiddenMessage,
            )
          : _Content(viewModel: viewModel),
    );
  }

  static Future<void> _compose(
    BuildContext context,
    CampaignsViewModel viewModel,
  ) async {
    final navigator = Navigator.of(context);
    final saved = await navigator.pushNamed<Object?>(
      RouteName.agencyNewCampaign,
    );
    if (saved is Campaign && context.mounted) {
      await navigator.pushNamed<Object?>(
        RouteName.agencyCampaign,
        arguments: ResourceArgs(saved.id),
      );
    }
    await viewModel.load();
  }
}

class const _Content({required final CampaignsViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final counts = viewModel.state.dataOrNull?.counts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenGutter,
            vertical: AppSpacing.sm,
          ),
          child: SelectField<CampaignStatus?>(
            label: 'Statut',
            value: viewModel.status,
            onChanged: viewModel.showStatus,
            options: [
              _option('Toutes', null, counts),
              _option('Brouillons', CampaignStatus.draft, counts),
              _option('Programmées', CampaignStatus.scheduled, counts),
              if ((counts?.sending ?? 0) > 0 ||
                  viewModel.status == CampaignStatus.sending)
                _option('En cours', CampaignStatus.sending, counts),
              _option('Envoyées', CampaignStatus.sent, counts),
              _option('Annulées', CampaignStatus.cancelled, counts),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: viewModel.load,
            child: AsyncBody<CampaignPage>(
              skeleton: SkeletonKind.list,
              state: viewModel.state,
              onRetry: viewModel.load,
              isEmpty: (page) => page.items.isEmpty,
              emptyTitle: 'Aucune diffusion',
              emptyMessage: viewModel.status == null
                  ? 'Créez une diffusion pour écrire à vos locataires ou à vos mandants.'
                  : 'Aucune diffusion dans cette catégorie.',
              builder: (context, page) =>
                  _List(viewModel: viewModel, page: page),
            ),
          ),
        ),
      ],
    );
  }

  SelectOption<CampaignStatus?> _option(
    String label,
    CampaignStatus? status,
    CampaignCounts? counts,
  ) => SelectOption(
    value: status,
    label: counts == null ? label : '$label · ${counts.of(status)}',
  );
}

class const _List({
  required final CampaignsViewModel viewModel,
  required final CampaignPage page,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = page.items;
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      itemCount: items.length + 2,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index == 0) return CampaignStatsSummary(stats: page.stats);
        if (index == items.length + 1) return _Footer(viewModel: viewModel);
        final campaign = items[index - 1];
        return RegisterRow(
          title: campaign.subject,
          subtitle: _subtitle(campaign),
          status: CampaignStatusPill(status: campaign.status),
          note: campaignDateNote(campaign),
          onTap: () => _open(context, campaign),
        );
      },
    );
  }

  String _subtitle(Campaign campaign) {
    final count = campaign.estimatedRecipientCount ?? campaign.recipientCount;
    return count > 0
        ? '${campaign.audienceLabel} · ${recipientsLabel(count)}'
        : campaign.audienceLabel;
  }

  Future<void> _open(BuildContext context, Campaign campaign) async {
    await Navigator.of(context).pushNamed<Object?>(
      RouteName.agencyCampaign,
      arguments: ResourceArgs(campaign.id),
    );
    await viewModel.load();
  }
}

class const _Footer({required final CampaignsViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hasMore = viewModel.state.dataOrNull?.hasMore ?? false;
    if (!hasMore && viewModel.actionError == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.actionError case final error?) ...[
          InlineMessage(message: error),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (hasMore)
          AppButton(
            label: 'Afficher plus',
            style: AppButtonStyle.outline,
            loading: viewModel.loadingMore,
            onPressed: viewModel.loadMore,
          ),
      ],
    );
  }
}
