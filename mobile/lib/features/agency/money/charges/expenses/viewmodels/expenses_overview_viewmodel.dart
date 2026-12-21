import '../../../../../../core/state/async_view_model.dart';
import '../../common/models/charges_enums.dart';
import '../models/expense_overview.dart';
import '../models/expense_queries.dart';
import '../services/expenses_service.dart';

class ExpensesOverviewViewModel(
  final ExpensesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<ExpensesOverview> {
  ExpensesQuery _query = const ExpensesQuery();

  ExpensesQuery get query => _query;

  @override
  Future<ExpensesOverview> fetch() =>
      _service.overviewAll(organization, _query);

  Future<void> _change(ExpensesQuery next) {
    _query = next;
    return load(keepPrevious: false);
  }

  Future<void> selectTab(String tab) => tab == _query.tab
      ? Future.value()
      : _change(
          ExpensesQuery(
            tab: tab,
            propertyId: _query.propertyId,
            categoryId: _query.categoryId,
            settlement: _query.settlement,
            from: _query.from,
            to: _query.to,
          ),
        );

  Future<void> applyFilters({
    String? propertyId,
    String? categoryId,
    ExpenseSettlement? settlement,
    DateTime? from,
    DateTime? to,
  }) => _change(
    ExpensesQuery(
      tab: _query.tab,
      propertyId: propertyId,
      categoryId: categoryId,
      settlement: settlement,
      from: from,
      to: to,
    ),
  );
}
