import '../models/journal_entry.dart';
import '../services/accounting_service.dart';
import 'accounting_loader.dart';

class EntryViewModel(
  final AccountingService _service,
  final String organization,
  final String entryId, {
  super.logger,
}) extends AccountingLoader<JournalEntry> {
  @override
  Future<JournalEntry> fetch() => _service.entry(organization, entryId);
}
