import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/nav_tile.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/campaign.dart';
import '../viewmodels/campaign_viewmodel.dart';
import '../widgets/campaign_actions.dart';
import '../widgets/campaign_sections.dart';

class const CampaignScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CampaignViewModel>();
    final campaign = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Diffusion',
      fallbackRoute: RouteName.agencyCampaigns,
      footer: campaign != null && campaign.status.sendable
          ? AppButton(
              label: 'Envoyer maintenant',
              expanded: true,
              loading: viewModel.busy,
              onPressed: () =>
                  CampaignActions.sendNow(context, viewModel, campaign),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<Campaign>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, data) =>
              _Body(campaign: data, viewModel: viewModel),
        ),
      ),
    );
  }
}

class const _Body({
  required final Campaign campaign,
  required final CampaignViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final busy = viewModel.busy;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        CampaignSummary(campaign: campaign),
        const SizedBox(height: AppSpacing.section),
        if (campaign.status.hasResults) ...[
          CampaignResultsSection(campaign: campaign),
          const SizedBox(height: AppSpacing.section),
        ],
        CampaignMessageSection(campaign: campaign),
        const SizedBox(height: AppSpacing.section),
        CampaignAudienceSection(campaign: campaign),
        const SizedBox(height: AppSpacing.section),
        CampaignAttachmentsSection(
          campaign: campaign,
          busy: busy,
          onAdd: () => CampaignActions.attach(context, viewModel),
          onRemove: (attachment) =>
              CampaignActions.detach(context, viewModel, attachment),
        ),
        if (campaign.status.sendable) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Actions'),
          RuledGroup(
            children: [
              if (campaign.status.editable) ...[
                NavTile(
                  icon: Icons.edit_outlined,
                  title: 'Modifier',
                  subtitle: 'Objet, message, destinataires',
                  onTap: () => busy
                      ? null
                      : CampaignActions.edit(context, viewModel, campaign),
                ),
                NavTile(
                  icon: Icons.mark_email_read_outlined,
                  title: 'Envoyer un test',
                  subtitle: 'Un exemplaire à votre adresse e-mail',
                  onTap: () => busy
                      ? null
                      : CampaignActions.sendTest(context, viewModel, campaign),
                ),
                NavTile(
                  icon: Icons.schedule_send_outlined,
                  title: 'Programmer l’envoi',
                  subtitle: 'Choisir une date et une heure',
                  onTap: () => busy
                      ? null
                      : CampaignActions.schedule(context, viewModel),
                ),
              ],
              if (campaign.status.cancellable)
                NavTile(
                  icon: Icons.event_busy_outlined,
                  title: 'Annuler la programmation',
                  subtitle: 'La diffusion ne partira pas',
                  onTap: () =>
                      busy ? null : CampaignActions.cancel(context, viewModel),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
