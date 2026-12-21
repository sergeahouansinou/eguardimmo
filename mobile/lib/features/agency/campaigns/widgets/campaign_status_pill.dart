import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/campaign.dart';

class const CampaignStatusPill({
  super.key,
  required final CampaignStatus status,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StatusPill(
    label: status.label,
    tone: switch (status) {
      CampaignStatus.draft => PillTone.neutral,
      CampaignStatus.scheduled => PillTone.info,
      CampaignStatus.sending => PillTone.warning,
      CampaignStatus.sent => PillTone.success,
      CampaignStatus.cancelled => PillTone.danger,
    },
  );
}

String campaignDateNote(Campaign campaign) {
  final date = campaign.referenceDate.toLocal();
  return switch (campaign.status) {
    CampaignStatus.draft => 'Créée le ${Formatters.dateLong(date)}',
    CampaignStatus.scheduled => 'Le ${Formatters.dateTime(date)}',
    CampaignStatus.sending => 'Depuis le ${Formatters.dateLong(date)}',
    CampaignStatus.sent => 'Le ${Formatters.dateLong(date)}',
    CampaignStatus.cancelled => 'Le ${Formatters.dateLong(date)}',
  };
}

String recipientsLabel(int count) =>
    count > 1 ? '$count destinataires' : '$count destinataire';
