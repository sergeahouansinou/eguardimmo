import 'package:flutter/material.dart';

import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_rent.dart';
import '../models/property_detail.dart';

Color _statusColor(RentStatus status) => switch (status) {
  RentStatus.paid => SpColors.okDark,
  RentStatus.late => HomeColors.error,
  RentStatus.pending => SpColors.warnDark,
};

/// Loyer du mois en cours pour le bien : appelé, encaissé et statut.
class const PropertyMonthCard({
  super.key,
  required final RentAmounts amounts,
  required final RentStatus? status,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final current = status;
    return RegGroup(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: KvTable(
            rows: [
              KvEntry('Loyer appelé', amounts.called.text),
              KvEntry(
                'Encaissé',
                amounts.collected.text,
                color: SpColors.okDark,
              ),
              if (current != null)
                KvEntry('Statut', current.label, color: _statusColor(current)),
            ],
          ),
        ),
      ],
    );
  }
}
