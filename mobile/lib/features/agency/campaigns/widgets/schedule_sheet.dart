import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../../../core/widgets/inline_message.dart';
import '../models/campaign_rules.dart';

Future<DateTime?> showScheduleSheet(
  BuildContext context, {
  required DateTime now,
}) => showAppSheet<DateTime>(context, builder: (_) => _ScheduleSheet(now: now));

class const _ScheduleSheet({required final DateTime now})
    extends StatefulWidget {
  @override
  State<_ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState() extends State<_ScheduleSheet> {
  late DateTime _when = CampaignRules.suggestedSchedule(widget.now);
  String? _error;

  Future<void> _pickDate() async {
    final today = DateTime(widget.now.year, widget.now.month, widget.now.day);
    final picked = await showWheelDate(
      context: context,
      initialDate: _when.isBefore(today) ? today : _when,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
    );
    if (picked == null) return;
    setState(() {
      _when = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _when.hour,
        _when.minute,
      );
      _error = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showWheelTime(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
    );
    if (picked == null) return;
    setState(() {
      _when = DateTime(
        _when.year,
        _when.month,
        _when.day,
        picked.hour,
        picked.minute,
      );
      _error = null;
    });
  }

  void _confirm() {
    final problem = CampaignRules.checkSchedule(_when, widget.now);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    Navigator.of(context).pop(_when);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time =
        '${_when.hour.toString().padLeft(2, '0')}:${_when.minute.toString().padLeft(2, '0')}';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Programmer l’envoi', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'L’envoi doit être prévu au moins 15 minutes à l’avance.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Date : ${Formatters.dateLong(_when)}',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: _pickDate,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Heure : $time',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: _pickTime,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_error case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        AppButton(label: 'Programmer', expanded: true, onPressed: _confirm),
      ],
    );
  }
}
