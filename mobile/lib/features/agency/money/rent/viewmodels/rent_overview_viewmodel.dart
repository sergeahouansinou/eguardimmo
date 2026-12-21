import '../../../../../core/state/async_view_model.dart';
import '../models/rent_overview.dart';
import '../services/rent_read_service.dart';

class RentOverviewViewModel(
  final RentReadService _service,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<RentOverview> {
  late DateTime _month = DateTime(clock().year, clock().month);
  int _tab = 0;

  DateTime get month => _month;
  int get tab => _tab;

  Future<void> shiftMonth(int delta) {
    _month = DateTime(_month.year, _month.month + delta);
    return load(keepPrevious: false);
  }

  Future<void> selectTab(int index) {
    if (index == _tab) return Future.value();
    _tab = index;
    return load(keepPrevious: false);
  }

  @override
  Future<RentOverview> fetch() => _service.overview(
    organization,
    month: _month,
    tab: RentReadService.overviewTabs[_tab],
  );
}
