import '../../../../core/state/async_view_model.dart';
import '../models/home_blocks.dart';
import '../services/agency_home_service.dart';

class ParkHealthViewModel(
  final AgencyHomeService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<ParkHealth?> {
  @override
  Future<ParkHealth?> fetch() => _service.park(organization);
}

class LandlordCountersViewModel(
  final AgencyHomeService _service,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<LandlordCounters?> {
  @override
  Future<LandlordCounters?> fetch() => _service.counters(organization, clock());
}

class MonthSpendViewModel(
  final AgencyHomeService _service,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<MonthSpend?> {
  @override
  Future<MonthSpend?> fetch() => _service.spend(organization, clock());
}

class WeekViewModel(
  final AgencyHomeService _service,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<List<WeekEvent>?> {
  @override
  Future<List<WeekEvent>?> fetch() => _service.week(organization, clock());
}

class LiveViewModel(
  final AgencyHomeService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<LiveEntry>?> {
  @override
  Future<List<LiveEntry>?> fetch() => _service.live(organization);
}

class MessagingUnreadViewModel(
  final AgencyHomeService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<MessagingUnread?> {
  @override
  Future<MessagingUnread?> fetch() => _service.unreadMessages(organization);
}
