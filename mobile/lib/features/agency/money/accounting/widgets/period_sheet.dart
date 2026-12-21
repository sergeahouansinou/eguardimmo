import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../widgets/date_field.dart';

typedef DateRange = ({DateTime from, DateTime to});

String rangeText(DateTime from, DateTime to) =>
    '${Formatters.dateLong(from)} – ${Formatters.dateLong(to)}';

Future<DateRange?> showPeriodSheet(
  BuildContext context, {
  required DateTime from,
  required DateTime to,
  String title = 'Période',
}) => showAppSheet<DateRange>(
  context,
  builder: (_) => _PeriodForm(title: title, from: from, to: to),
);

class const _PeriodForm({
  required final String title,
  required final DateTime from,
  required final DateTime to,
}) extends StatefulWidget {
  @override
  State<_PeriodForm> createState() => _PeriodFormState();
}

class _PeriodFormState() extends State<_PeriodForm> {
  late DateTime _from = widget.from;
  late DateTime _to = widget.to;

  bool get _invalid => _to.isBefore(_from);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DateField(
          label: 'Du',
          value: _from,
          firstDate: DateTime(2000),
          lastDate: DateTime(DateTime.now().year + 1),
          onChanged: (day) => setState(() => _from = day),
        ),
        const SizedBox(height: AppSpacing.md),
        DateField(
          label: 'Au',
          value: _to,
          firstDate: DateTime(2000),
          lastDate: DateTime(DateTime.now().year + 1),
          onChanged: (day) => setState(() => _to = day),
        ),
        if (_invalid) ...[
          const SizedBox(height: AppSpacing.md),
          const InlineMessage(
            message: 'La date de fin précède la date de début.',
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Appliquer',
          expanded: true,
          onPressed: _invalid
              ? null
              : () => Navigator.of(context).pop((from: _from, to: _to)),
        ),
      ],
    );
  }
}
