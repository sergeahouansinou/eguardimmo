import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/campaign.dart';
import '../models/campaign_codes.dart';
import '../models/campaign_list.dart';
import '../services/campaigns_service.dart';

class CampaignsViewModel(
  final CampaignsService _service,
  final String _organization, {
  super.logger,
}) extends AsyncViewModel<CampaignPage> {
  CampaignStatus? _status;
  bool _roleForbidden = false;
  bool _loadingMore = false;
  String? _actionError;

  CampaignStatus? get status => _status;
  bool get roleForbidden => _roleForbidden;
  bool get loadingMore => _loadingMore;
  String? get actionError => _actionError;

  @override
  Future<CampaignPage> fetch() async {
    try {
      final page = await _service.list(_organization, status: _status);
      _roleForbidden = false;
      return page;
    } on ApiException catch (error) {
      _roleForbidden = error.code == CampaignCodes.roleForbidden;
      rethrow;
    }
  }

  @override
  String messageFor(ApiException error) =>
      error.code == CampaignCodes.roleForbidden
      ? CampaignCodes.roleForbiddenMessage
      : ApiErrorText.of(error);

  Future<void> showStatus(CampaignStatus? status) {
    if (status == _status) return Future.value();
    _status = status;
    return load(keepPrevious: false);
  }

  Future<void> loadMore() async {
    final current = state.dataOrNull;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || _loadingMore) return;
    _loadingMore = true;
    _actionError = null;
    notifySafely();
    try {
      final next = await _service.list(
        _organization,
        status: _status,
        cursor: cursor,
      );
      replaceData(current.appended(next));
    } on ApiException catch (error) {
      _actionError = ApiErrorText.of(error);
    } finally {
      _loadingMore = false;
      notifySafely();
    }
  }
}
