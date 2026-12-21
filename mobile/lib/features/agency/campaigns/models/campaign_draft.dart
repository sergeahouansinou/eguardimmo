import 'campaign.dart';

class const CampaignDraft({
  required final String subject,
  required final String body,
  required final CampaignAudience audience,
  required final List<String> buildingIds,
  required final bool copyToHistory,
}) {
  Map<String, Object?> toJson({int? lockVersion}) => {
    'subject': subject,
    'body': body,
    'audience': audience.wire,
    'building_ids': buildingIds,
    'copy_to_history': copyToHistory,
    'lock_version': ?lockVersion,
  };
}

class const CampaignTestSent({
  required final String sentTo,
  required final String subject,
}) {}
