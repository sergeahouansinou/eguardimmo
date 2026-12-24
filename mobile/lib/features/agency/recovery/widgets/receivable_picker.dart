import '../../../../core/utils/formatters.dart';
import '../models/debtor_account.dart';

String receivableTitle(Receivable receivable) {
  final period = receivable.periodStart == null || receivable.periodEnd == null
      ? null
      : Formatters.dateRange(receivable.periodStart!, receivable.periodEnd!);
  return receivable.isInvoice
      ? 'Facture ${receivable.reference ?? ''}'.trim()
      : 'Loyer ${period ?? Formatters.dateLong(receivable.dueDate)}';
}
