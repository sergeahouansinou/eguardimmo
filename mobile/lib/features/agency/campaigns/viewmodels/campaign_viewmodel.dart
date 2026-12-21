import 'dart:typed_data';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/campaign.dart';
import '../models/campaign_codes.dart';
import '../models/campaign_draft.dart';
import '../services/campaigns_service.dart';

class CampaignViewModel(
  final CampaignsService _service,
  final String _organization,
  final String _id, {
  super.logger,
}) extends AsyncViewModel<Campaign> {
  bool _busy = false;

  bool get busy => _busy;

  @override
  Future<Campaign> fetch() => _service.show(_organization, _id);

  @override
  String messageFor(ApiException error) =>
      error.code == CampaignCodes.roleForbidden
      ? CampaignCodes.roleForbiddenMessage
      : ApiErrorText.of(error);

  Future<Campaign> send() => _apply(() => _service.send(_organization, _id));

  Future<Campaign> schedule(DateTime when) =>
      _apply(() => _service.schedule(_organization, _id, when));

  Future<Campaign> cancel() =>
      _apply(() => _service.cancel(_organization, _id));

  Future<CampaignTestSent> sendTest(Campaign campaign) => _run(
    () => _service.sendTest(
      _organization,
      subject: campaign.subject,
      body: campaign.body ?? '',
      audience: campaign.audience,
    ),
  );

  Future<bool> attach({required Uint8List bytes, required String name}) =>
      _run(() async {
        await _service.uploadAttachment(
          _organization,
          _id,
          bytes: bytes,
          name: name,
        );
        await load();
        return true;
      });

  Future<bool> detach(String attachmentId) => _run(() async {
    await _service.removeAttachment(_organization, _id, attachmentId);
    await load();
    return true;
  });

  Future<Campaign> _apply(Future<Campaign> Function() call) => _run(() async {
    final campaign = await call();
    replaceData(campaign);
    return campaign;
  });

  Future<T> _run<T>(Future<T> Function() call) async {
    _busy = true;
    notifySafely();
    try {
      return await call();
    } finally {
      _busy = false;
      notifySafely();
    }
  }
}
