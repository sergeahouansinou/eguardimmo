import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/attachment_picker.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../models/campaign.dart';
import '../models/campaign_draft.dart';
import '../models/campaign_rules.dart';
import '../viewmodels/campaign_viewmodel.dart';
import 'campaign_feedback.dart';
import 'schedule_sheet.dart';

abstract final class CampaignActions() {
  static Future<void> edit(
    BuildContext context,
    CampaignViewModel viewModel,
    Campaign campaign,
  ) async {
    final saved = await Navigator.of(context).pushNamed<Object?>(
      RouteName.agencyNewCampaign,
      arguments: ItemArgs<Campaign>(campaign),
    );
    if (saved != null) await viewModel.load();
  }

  static Future<void> sendNow(
    BuildContext context,
    CampaignViewModel viewModel,
    Campaign campaign,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Envoyer maintenant ?',
      message:
          '« ${campaign.subject} » part immédiatement vers : ${campaign.audienceLabel}. Elle ne pourra plus être modifiée.',
      confirmLabel: 'Envoyer',
      keepLabel: 'Pas maintenant',
      destructive: false,
    );
    if (!confirmed || !context.mounted) return;
    await runCampaignWrite<Campaign>(
      context,
      viewModel.send,
      reauth: true,
      success: (_) => 'Envoi lancé.',
    );
  }

  static Future<void> schedule(
    BuildContext context,
    CampaignViewModel viewModel,
  ) async {
    final when = await showScheduleSheet(
      context,
      now: context.read<AppClock>().now(),
    );
    if (when == null || !context.mounted) return;
    await runCampaignWrite<Campaign>(
      context,
      () => viewModel.schedule(when),
      reauth: true,
      success: (_) => 'Envoi programmé le ${Formatters.dateTime(when)}.',
    );
  }

  static Future<void> cancel(
    BuildContext context,
    CampaignViewModel viewModel,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler la diffusion ?',
      message: 'La diffusion programmée ne partira pas.',
      confirmLabel: 'Annuler la diffusion',
      keepLabel: 'Conserver',
    );
    if (!confirmed || !context.mounted) return;
    await runCampaignWrite<Campaign>(
      context,
      viewModel.cancel,
      success: (_) => 'Diffusion annulée.',
    );
  }

  static Future<void> sendTest(
    BuildContext context,
    CampaignViewModel viewModel,
    Campaign campaign,
  ) => runCampaignWrite<CampaignTestSent>(
    context,
    () => viewModel.sendTest(campaign),
    success: (sent) => sent is CampaignTestSent
        ? 'Test envoyé à ${sent.sentTo}.'
        : 'Test envoyé.',
  );

  static Future<void> attach(
    BuildContext context,
    CampaignViewModel viewModel,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await context.read<AttachmentPicker>().pick(
      extensions: const {'pdf'},
    );
    if (picked.isEmpty || !context.mounted) return;
    final file = picked.first;
    if (file.bytes.length > CampaignRules.maxAttachmentBytes) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Ce PDF dépasse 5 Mo.')),
      );
      return;
    }
    await runCampaignWrite<bool>(
      context,
      () => viewModel.attach(bytes: file.bytes, name: file.name),
      success: (_) => 'PDF joint.',
    );
  }

  static Future<void> detach(
    BuildContext context,
    CampaignViewModel viewModel,
    CampaignAttachment attachment,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Retirer cette pièce jointe ?',
      message: attachment.name,
      confirmLabel: 'Retirer',
      keepLabel: 'Conserver',
    );
    if (!confirmed || !context.mounted) return;
    await runCampaignWrite<bool>(
      context,
      () => viewModel.detach(attachment.id),
      success: (_) => 'Pièce jointe retirée.',
    );
  }
}
