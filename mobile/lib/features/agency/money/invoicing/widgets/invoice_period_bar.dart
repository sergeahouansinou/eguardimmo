import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/services/app_clock.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../widgets/date_field.dart';
import '../models/invoice_query.dart';

/// Période d'émission envoyée au serveur : raccourcis puis dates libres.
class const InvoicePeriodBar({
  super.key,
  required final InvoicePeriod period,
  required final ValueChanged<InvoicePeriod> onChanged,
}) extends StatelessWidget {
  static InvoicePeriod thisMonth(DateTime now) => InvoicePeriod(
    from: DateTime(now.year, now.month),
    to: DateTime(now.year, now.month + 1, 0),
  );

  static InvoicePeriod lastMonth(DateTime now) => InvoicePeriod(
    from: DateTime(now.year, now.month - 1),
    to: DateTime(now.year, now.month, 0),
  );

  static InvoicePeriod thisYear(DateTime now) =>
      InvoicePeriod(from: DateTime(now.year), to: DateTime(now.year, 12, 31));

  @override
  Widget build(BuildContext context) {
    final now = context.read<AppClock>().now();
    final presets = [
      ('Toutes dates', const InvoicePeriod()),
      ('Ce mois', thisMonth(now)),
      ('Mois dernier', lastMonth(now)),
      ('Cette année', thisYear(now)),
    ];
    final custom = !presets.any((preset) => preset.$2 == period);
    final chips = [
      for (final (label, value) in presets)
        AppChoiceChip(
          label: label,
          selected: value == period,
          onSelected: () => onChanged(value),
        ),
      AppChoiceChip(
        label: custom ? 'Dates choisies' : 'Choisir des dates',
        selected: custom,
        onSelected: () async {
          final picked = await showAppSheet<InvoicePeriod>(
            context,
            builder: (_) => _PeriodSheet(initial: period),
          );
          if (picked != null) onChanged(picked);
        },
      ),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            chips[i],
          ],
        ],
      ),
    );
  }
}

class const _PeriodSheet({required final InvoicePeriod initial})
    extends StatefulWidget {
  @override
  State<_PeriodSheet> createState() => _PeriodSheetState();
}

class _PeriodSheetState() extends State<_PeriodSheet> {
  late DateTime? _from = widget.initial.from;
  late DateTime? _to = widget.initial.to;

  @override
  Widget build(BuildContext context) {
    final period = InvoicePeriod(from: _from, to: _to);
    return FormSheet(
      title: 'Période d’émission',
      submitLabel: 'Appliquer',
      error: period.isValid
          ? null
          : 'La date de début doit précéder la date de fin.',
      onSubmit: () {
        if (period.isValid) Navigator.of(context).pop(period);
      },
      children: [
        DateField(
          label: 'Du',
          value: _from,
          onChanged: (day) => setState(() => _from = day),
        ),
        DateField(
          label: 'Au',
          value: _to,
          onChanged: (day) => setState(() => _to = day),
        ),
        AppButton(
          label: 'Effacer les dates',
          style: AppButtonStyle.ghost,
          onPressed: () => Navigator.of(context).pop(const InvoicePeriod()),
        ),
      ],
    );
  }
}
