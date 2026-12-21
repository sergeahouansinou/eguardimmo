import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';

class const LeaseBalance({
  required final String leaseId,
  required final Money balance,
  required final Money overdue,
  required final Money advance,
  required final int unpaidCount,
  required final DateTime? oldestUnpaidDueDate,
}) {
  factory LeaseBalance.fromJson(Map<String, Object?> json) => LeaseBalance(
    leaseId: Json.string(json, 'lease_id'),
    balance: Money.fromJson(json, 'balance'),
    overdue: Money.fromJson(json, 'overdue'),
    advance: Money.fromJson(json, 'advance'),
    unpaidCount: Json.integer(json, 'unpaid_count'),
    oldestUnpaidDueDate: json['oldest_unpaid_due_date'] == null
        ? null
        : Json.day(json, 'oldest_unpaid_due_date'),
  );
}
