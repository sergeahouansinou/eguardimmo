import '../services/accounting_service.dart';
import 'accounting_loader.dart';

/// Devises portant des écritures, déduites des soldes du serveur.
class CurrenciesViewModel(
  final AccountingService _service,
  final String organization, {
  super.logger,
}) extends AccountingLoader<List<String>> {
  @override
  Future<List<String>> fetch() async {
    final accounts = await _service.accounts(organization);
    return {for (final account in accounts) ...account.currencies}.toList()
      ..sort();
  }
}
