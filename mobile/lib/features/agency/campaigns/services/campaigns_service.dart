import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/campaign.dart';
import '../models/campaign_audience.dart';
import '../models/campaign_draft.dart';
import '../models/campaign_list.dart';

class const CampaignsService(final ApiClient _api) {
  static const pageSize = 25;

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/campaigns';

  String _one(String organization, String id) =>
      '${_base(organization)}/${PathIds.uuid(id)}';

  Future<CampaignPage> list(
    String organization, {
    CampaignStatus? status,
    String? cursor,
  }) async => CampaignPage.fromJson(
    await _api.get(
      _base(organization),
      query: {'per_page': pageSize, 'cursor': ?cursor, 'status': ?status?.wire},
    ),
  );

  Future<List<AudienceOption>> audiences(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_base(organization)}/audiences'),
      'audiences',
    ))
      AudienceOption.fromJson(Json.object(entry, 'audience')),
  ];

  Future<Campaign> show(String organization, String id) async =>
      _campaign(await _api.get(_one(organization, id)));

  Future<Campaign> create(String organization, CampaignDraft draft) async =>
      _campaign(await _api.post(_base(organization), body: draft.toJson()));

  Future<Campaign> update(
    String organization,
    String id,
    CampaignDraft draft, {
    required int lockVersion,
  }) async => _campaign(
    await _api.patch(
      _one(organization, id),
      body: draft.toJson(lockVersion: lockVersion),
    ),
  );

  Future<Campaign> cancel(String organization, String id) async =>
      _campaign(await _api.post('${_one(organization, id)}/cancel'));

  Future<Campaign> send(String organization, String id) async =>
      _campaign(await _api.post('${_one(organization, id)}/send'));

  Future<Campaign> schedule(
    String organization,
    String id,
    DateTime when,
  ) async => _campaign(
    await _api.post(
      '${_one(organization, id)}/schedule',
      body: {'scheduled_at': when.toUtc().toIso8601String()},
    ),
  );

  Future<CampaignAttachment> uploadAttachment(
    String organization,
    String id, {
    required Uint8List bytes,
    required String name,
  }) async => CampaignAttachment.fromJson(
    Json.data(
      await _api.post(
        '${_one(organization, id)}/attachments',
        body: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            bytes,
            filename: name,
            contentType: DioMediaType.parse('application/pdf'),
          ),
        }),
      ),
      'pièce jointe',
    ),
  );

  Future<void> removeAttachment(
    String organization,
    String id,
    String attachmentId,
  ) => _api.delete(
    '${_one(organization, id)}/attachments/${PathIds.uuid(attachmentId)}',
  );

  Future<CampaignTestSent> sendTest(
    String organization, {
    required String subject,
    required String body,
    required CampaignAudience audience,
  }) async {
    final data = Json.data(
      await _api.post(
        '${_base(organization)}/test',
        body: {'subject': subject, 'body': body, 'audience': audience.wire},
      ),
      'test',
    );
    return CampaignTestSent(
      sentTo: Json.string(data, 'sent_to'),
      subject: Json.string(data, 'subject'),
    );
  }

  static Campaign _campaign(Object? body) =>
      Campaign.fromJson(Json.data(body, 'diffusion'));
}
