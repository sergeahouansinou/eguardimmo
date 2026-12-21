import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/load_state.dart';
import '../models/analytics_messages.dart';
import '../models/analytics_period.dart';
import '../models/finance_models.dart';
import '../services/analytics_service.dart';

/// Vue financière lue sur la période choisie à l'écran : elle ne charge qu'à
/// la première ouverture de son onglet, puis quand la période change.
abstract class FinancePeriodViewModel<T>(
  final AnalyticsService service,
  final String organization,
  final AppClock _clock, {
  super.logger,
}) extends AsyncViewModel<T> {
  AnalyticsPeriod _period = AnalyticsPeriod.last12;
  AnalyticsPeriod? _loaded;

  @protected
  ({String from, String to}) get range => _period.range(_clock.now());

  @override
  String messageFor(ApiException error) => AnalyticsMessages.read(error);

  Future<void> show(AnalyticsPeriod period) {
    if (_loaded == period && state is! Failed<T>) return Future.value();
    _period = period;
    _loaded = period;
    return load(keepPrevious: false);
  }
}

class FinanceRevenueViewModel(
  super.service,
  super.organization,
  super.clock, {
  super.logger,
}) extends FinancePeriodViewModel<FinanceRevenueExpenses> {
  @override
  Future<FinanceRevenueExpenses> fetch() =>
      service.revenueExpenses(organization, range.from, range.to);
}

class FinanceOccupancyViewModel(
  super.service,
  super.organization,
  super.clock, {
  super.logger,
}) extends FinancePeriodViewModel<FinanceOccupancy> {
  @override
  Future<FinanceOccupancy> fetch() =>
      service.occupancy(organization, range.from, range.to);
}

class FinanceAgingViewModel(
  final AnalyticsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<FinanceAging> {
  bool _requested = false;

  @override
  Future<FinanceAging> fetch() => _service.aging(organization);

  @override
  String messageFor(ApiException error) => AnalyticsMessages.read(error);

  Future<void> ensureLoaded() {
    if (_requested && state is! Failed<FinanceAging>) return Future.value();
    _requested = true;
    return load();
  }
}
