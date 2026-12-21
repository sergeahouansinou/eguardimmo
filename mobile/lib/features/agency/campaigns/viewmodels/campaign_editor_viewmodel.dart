import '../../../../core/state/async_view_model.dart';
import '../models/campaign.dart';
import '../models/campaign_audience.dart';
import '../models/campaign_draft.dart';
import '../services/campaigns_service.dart';

class CampaignEditorViewModel(
  final CampaignsService _service,
  final String _organization, {
  final Campaign? campaign,
  super.logger,
}) extends AsyncViewModel<List<AudienceOption>> {
  late CampaignAudience _audience =
      campaign?.audience ?? CampaignAudience.tenants;
  late final Set<String> _buildingIds = {...?campaign?.buildingIds};
  late bool _copyToHistory = campaign?.copyToHistory ?? true;
  late int? _lockVersion = campaign?.lockVersion;
  bool _saving = false;

  CampaignAudience get audience => _audience;
  Set<String> get buildingIds => Set.unmodifiable(_buildingIds);
  bool get copyToHistory => _copyToHistory;
  bool get saving => _saving;
  bool get editing => campaign != null;

  AudienceOption? get selectedOption {
    for (final option in state.dataOrNull ?? const <AudienceOption>[]) {
      if (option.audience == _audience) return option;
    }
    return null;
  }

  @override
  Future<List<AudienceOption>> fetch() async {
    final options = await _service.audiences(_organization);
    if (!editing &&
        options.isNotEmpty &&
        !options.any((option) => option.audience == _audience)) {
      _audience = options.first.audience;
    }
    return options;
  }

  void selectAudience(CampaignAudience audience) {
    if (audience == _audience) return;
    _audience = audience;
    _buildingIds.clear();
    notifySafely();
  }

  void toggleBuilding(String id) {
    if (!_buildingIds.remove(id)) _buildingIds.add(id);
    notifySafely();
  }

  void setCopyToHistory(bool value) {
    _copyToHistory = value;
    notifySafely();
  }

  Future<Campaign> save({required String subject, required String body}) async {
    _saving = true;
    notifySafely();
    try {
      final draft = CampaignDraft(
        subject: subject.trim(),
        body: body.trim(),
        audience: _audience,
        buildingIds: _buildingIds.toList(),
        copyToHistory: _copyToHistory,
      );
      final saved = switch (campaign) {
        final existing? => await _service.update(
          _organization,
          existing.id,
          draft,
          lockVersion: _lockVersion!,
        ),
        null => await _service.create(_organization, draft),
      };
      _lockVersion = saved.lockVersion;
      return saved;
    } finally {
      _saving = false;
      notifySafely();
    }
  }

  Future<Campaign> reloadCampaign() async {
    final fresh = await _service.show(_organization, campaign!.id);
    _audience = fresh.audience;
    _buildingIds
      ..clear()
      ..addAll(fresh.buildingIds);
    _copyToHistory = fresh.copyToHistory;
    _lockVersion = fresh.lockVersion;
    notifySafely();
    return fresh;
  }
}
