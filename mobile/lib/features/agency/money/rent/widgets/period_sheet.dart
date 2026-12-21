import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../widgets/date_field.dart';

typedef Period = ({DateTime? from, DateTime? to});
Future<Period?> pickPeriod(BuildContext context, Period current) =>
    showAppSheet<Period>(
      context,
      builder: (_) => _PeriodSheet(current: current),
    );

class const _PeriodSheet({required final Period current})
    extends StatefulWidget {
  @override
  State<_PeriodSheet> createState() => _PeriodSheetState();
}

class _PeriodSheetState() extends State<_PeriodSheet> {
  late DateTime? _from = widget.current.from;
  late DateTime? _to = widget.current.to;
  String? _error;

  void _apply() {
    final from = _from;
    final to = _to;
    if (from != null && to != null && to.isBefore(from)) {
      setState(
        () =>
            _error = 'La date de début doit être antérieure à la date de fin.',
      );
      return;
    }
    Navigator.of(context).pop((from: from, to: to));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Période des échéances',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DateField(
          label: 'Échéance à partir du',
          value: _from,
          placeholder: 'Ex. 1 déc. 2026',
          onChanged: (date) => setState(() {
            _from = date;
            _error = null;
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        DateField(
          label: 'Échéance jusqu’au',
          value: _to,
          placeholder: 'Ex. 31 déc. 2026',
          onChanged: (date) => setState(() {
            _to = date;
            _error = null;
          }),
        ),
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(label: 'Appliquer', expanded: true, onPressed: _apply),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Toutes les dates',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () => Navigator.of(context).pop((from: null, to: null)),
        ),
      ],
    );
  }
}
