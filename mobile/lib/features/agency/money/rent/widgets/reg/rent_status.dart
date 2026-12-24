import '../../models/rent_enums.dart';
import 'reg_style.dart';

extension InstallmentStatusTone on InstallmentStatus {
  RegTone get regTone => switch (this) {
    InstallmentStatus.upcoming => RegTone.info,
    InstallmentStatus.issued => RegTone.warning,
    InstallmentStatus.partiallyPaid => RegTone.warning,
    InstallmentStatus.paid => RegTone.success,
    InstallmentStatus.cancelled => RegTone.neutral,
  };
}
