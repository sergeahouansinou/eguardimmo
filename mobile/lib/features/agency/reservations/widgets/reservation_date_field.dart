import 'package:flutter/material.dart';

import '../../../../core/widgets/date_wheel.dart';
import '../../kit/kit_fields.dart';
import '../display/reservation_format.dart';
import 'reservation_icons.dart';

/// Champ date : « jj/mm/aaaa » tant que rien n'est choisi, sélecteur natif.
class const ReservationDateField({
  super.key,
  required final DateTime? value,
  required final ValueChanged<DateTime> onChanged,
  required final DateTime first,
  required final DateTime last,
  required final String label,
  final DateTime? initial,
  final bool invalid = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitPickField(
    value: value == null ? null : ReservationFormat.numericDay(value!),
    placeholder: 'jj/mm/aaaa',
    invalid: invalid,
    trailing: ReservationIcons.calendar,
    semanticLabel: label,
    onTap: () async {
      final start = value ?? initial ?? first;
      final picked = await showWheelDate(
        context: context,
        initialDate: start.isBefore(first)
            ? first
            : (start.isAfter(last) ? last : start),
        firstDate: first,
        lastDate: last,
        helpText: label,
      );
      if (picked != null) onChanged(ReservationFormat.dayOf(picked));
    },
  );
}
