import '../../../../../core/models/money.dart';
import 'installment.dart';
import 'lease_info.dart';
import 'rent_enums.dart';

class const BillingChoice({
  required final LeaseInfo lease,
  required final Money? latestTotal,
  required final int generated,
  required final Installment? latest,
}) {}

class const NewInstallmentData({
  required final List<BillingChoice> choices,
  required final bool truncated,
}) {
  static NewInstallmentData build(
    List<LeaseInfo> leases,
    List<Installment> installments,
    bool truncated,
  ) {
    final byLease = <String, List<Installment>>{};
    for (final item in installments) {
      if (!item.isAdjustment) (byLease[item.leaseId] ??= []).add(item);
    }
    final choices = <BillingChoice>[];
    for (final lease in leases) {
      if (lease.phase == 'draft' || lease.isEnded) continue;
      final items = [...?byLease[lease.id]]
        ..sort((a, b) => a.periodStart.compareTo(b.periodStart));
      final live = [
        for (final item in items)
          if (item.status != InstallmentStatus.cancelled) item,
      ];
      choices.add(
        BillingChoice(
          lease: lease,
          latestTotal: live.isEmpty ? null : live.last.total,
          generated: items.length,
          latest: items.isEmpty ? null : items.last,
        ),
      );
    }
    return NewInstallmentData(choices: choices, truncated: truncated);
  }

  BillingChoice? byId(String? id) {
    for (final choice in choices) {
      if (choice.lease.id == id) return choice;
    }
    return null;
  }
}

class const GenerationOutcome({
  required final int created,
  required final int existing,
  required final int issued,
}) {
  bool get nothingToDo => created == 0 && issued == 0;
}
