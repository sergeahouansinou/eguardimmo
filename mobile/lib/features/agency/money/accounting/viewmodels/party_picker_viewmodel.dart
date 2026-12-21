import '../models/sub_account.dart';
import '../services/accounting_service.dart';
import 'accounting_loader.dart';

class PartyPickerViewModel(
  final AccountingService _service,
  final String organization,
  final String account,
  final String currency, {
  super.logger,
}) extends AccountingLoader<PartyBalancePage> {
  String _query = '';

  @override
  Future<PartyBalancePage> fetch() => _service.parties(
    organization,
    account: account,
    currency: currency,
    query: _query,
  );

  Future<void> search(String query) {
    if (query.trim() == _query) return Future.value();
    _query = query.trim();
    return load(keepPrevious: false);
  }
}
