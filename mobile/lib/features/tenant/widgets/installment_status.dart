import '../../spaces/widgets/reg_widgets.dart';
import '../models/installment.dart';

enum InstallmentKind() {
  due,
  late,
  partial,
  paid,
}

extension InstallmentPresentation on Installment {
  InstallmentKind get kind {
    if (status == InstallmentStatus.paid) return InstallmentKind.paid;
    if (isOverdue) return InstallmentKind.late;
    if (status == InstallmentStatus.partiallyPaid) {
      return InstallmentKind.partial;
    }
    return InstallmentKind.due;
  }

  StatusPart get statusPart => switch (status) {
    InstallmentStatus.paid => const StatusPart('Payée', StatusTone.ok),
    InstallmentStatus.partiallyPaid => const StatusPart(
      'Partielle',
      StatusTone.warn,
    ),
    InstallmentStatus.issued => const StatusPart('À payer', StatusTone.info),
  };

  StatusPart? get latePart => isOverdue && isOpen
      ? const StatusPart('En retard', StatusTone.error)
      : null;
}
