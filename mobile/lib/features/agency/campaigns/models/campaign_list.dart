import '../../../../core/utils/json_reader.dart';
import 'campaign.dart';

class const CampaignCounts({
  required final int all,
  required final int draft,
  required final int scheduled,
  required final int sending,
  required final int sent,
  required final int cancelled,
}) {
  factory CampaignCounts.fromJson(Map<String, Object?> json) => CampaignCounts(
    all: Json.integer(json, 'all'),
    draft: Json.integer(json, 'draft'),
    scheduled: Json.integer(json, 'scheduled'),
    sending: Json.integer(json, 'sending'),
    sent: Json.integer(json, 'sent'),
    cancelled: Json.integer(json, 'cancelled'),
  );

  int of(CampaignStatus? status) => switch (status) {
    null => all,
    CampaignStatus.draft => draft,
    CampaignStatus.scheduled => scheduled,
    CampaignStatus.sending => sending,
    CampaignStatus.sent => sent,
    CampaignStatus.cancelled => cancelled,
  };
}

class const CampaignStats({
  required final int thisMonth,
  required final int sentCount,
  required final int? readRatePercent,
  required final int failures,
  required final int skippedNoEmail,
}) {
  factory CampaignStats.fromJson(Map<String, Object?> json) => CampaignStats(
    thisMonth: Json.integer(json, 'this_month'),
    sentCount: Json.integer(json, 'sent_count'),
    readRatePercent: Json.integerOrNull(json, 'read_rate_percent'),
    failures: Json.integer(json, 'failures'),
    skippedNoEmail: Json.integer(json, 'skipped_no_email'),
  );
}

class const CampaignPage({
  required final List<Campaign> items,
  required final CampaignCounts counts,
  required final CampaignStats stats,
  required final String? nextCursor,
}) {
  factory CampaignPage.fromJson(Object? body) {
    final root = Json.object(body, 'diffusions');
    return CampaignPage(
      items: [
        for (final entry in Json.dataList(root, 'diffusions'))
          Campaign.fromJson(Json.object(entry, 'diffusion')),
      ],
      counts: CampaignCounts.fromJson(Json.child(root, 'counts')),
      stats: CampaignStats.fromJson(Json.child(root, 'stats')),
      nextCursor: Json.stringOrNull(Json.child(root, 'meta'), 'next_cursor'),
    );
  }

  bool get hasMore => nextCursor != null;

  CampaignPage appended(CampaignPage next) => CampaignPage(
    items: [...items, ...next.items],
    counts: next.counts,
    stats: next.stats,
    nextCursor: next.nextCursor,
  );
}
