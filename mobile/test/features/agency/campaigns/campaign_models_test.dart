import 'package:eguardimmo/core/utils/json_reader.dart';
import 'package:eguardimmo/features/agency/campaigns/models/campaign.dart';
import 'package:eguardimmo/features/agency/campaigns/models/campaign_audience.dart';
import 'package:eguardimmo/features/agency/campaigns/models/campaign_list.dart';
import 'package:eguardimmo/features/agency/campaigns/models/campaign_rules.dart';
import 'package:eguardimmo/features/agency/campaigns/widgets/merge_field_chips.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';

void main() {
  test('la liste lit diffusions, compteurs, chiffres et curseur', () {
    final page = CampaignPage.fromJson(apiFixture('campaigns/list'));
    expect(page.items.map((c) => c.status), [
      CampaignStatus.draft,
      CampaignStatus.scheduled,
      CampaignStatus.sent,
    ]);
    expect(page.items.first.estimatedRecipientCount, 42);
    expect(page.counts.of(CampaignStatus.draft), 2);
    expect(page.counts.of(null), 12);
    expect(page.stats.readRatePercent, 50);
    expect(page.nextCursor, 'eyJpZCI6Mn0');
    final last = CampaignPage.fromJson(apiFixture('campaigns/list_page2'));
    expect(last.hasMore, isFalse);
    expect(page.appended(last).items, hasLength(4));
  });

  test('le taux de lecture est absent sans envoi', () {
    final page = CampaignPage.fromJson(apiFixture('campaigns/list_empty'));
    expect(page.stats.readRatePercent, isNull);
  });

  test('le détail lit audience, pièces jointes et résultats', () {
    final sent = Campaign.fromJson(
      Json.data(apiFixture('campaigns/sent_detail'), 'diffusion'),
    );
    expect(sent.audience, CampaignAudience.mandants);
    expect(sent.metrics.read, 19);
    expect(sent.attachments.single.name, 'convocation.pdf');
    expect(sent.status.hasResults, isTrue);
    expect(sent.status.sendable, isFalse);
  });

  test('un statut inconnu est une erreur, pas une valeur par défaut', () {
    expect(() => CampaignStatus.parse('archived'), throwsFormatException);
  });

  test('les audiences chiffrent les immeubles choisis', () {
    final options = [
      for (final entry in Json.dataList(
        apiFixture('campaigns/audiences'),
        'audiences',
      ))
        AudienceOption.fromJson(Json.object(entry, 'audience')),
    ];
    final tenants = options.first;
    expect(tenants.recipientsFor({}), 120);
    expect(tenants.recipientsFor({tenants.buildings.first.id}), 12);
    expect(tenants.withoutEmailFor({tenants.buildings.first.id}), 1);
    expect(options.last.audience, CampaignAudience.mandants);
  });

  test('la programmation exige 15 minutes d’avance', () {
    final now = DateTime(2026, 11, 15, 12);
    expect(
      CampaignRules.checkSchedule(DateTime(2026, 11, 15, 12, 14), now),
      isNotNull,
    );
    expect(
      CampaignRules.checkSchedule(DateTime(2026, 11, 15, 12, 15), now),
      isNull,
    );
    expect(
      CampaignRules.checkSchedule(DateTime(2026, 11, 14, 12), now),
      isNotNull,
    );
    expect(CampaignRules.suggestedSchedule(now), DateTime(2026, 11, 16, 9));
  });

  test('un champ de fusion s’insère au curseur', () {
    final controller = TextEditingController(text: 'Bonjour , merci.')
      ..selection = const TextSelection.collapsed(offset: 8);
    MergeFieldChips.insert(controller, 'Prénom');
    expect(controller.text, 'Bonjour {{ Prénom }}, merci.');
    expect(controller.selection.baseOffset, 8 + '{{ Prénom }}'.length);
  });
}
