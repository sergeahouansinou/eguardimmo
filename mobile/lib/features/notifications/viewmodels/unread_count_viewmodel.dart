import '../../../core/state/async_view_model.dart';
import '../services/notifications_service.dart';

class UnreadCountViewModel(final NotificationsService _service, {super.logger})
    extends AsyncViewModel<int> {
  @override
  Future<int> fetch() => _service.unreadCount();
}
