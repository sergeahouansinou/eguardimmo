import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'app_button.dart';
import 'app_sheet.dart';

/// Choix d'un jour par roulettes, dans les bornes données.
Future<DateTime?> showWheelDate({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? initialDate,
  String? helpText,
}) async {
  final first = DateUtils.dateOnly(firstDate);
  final last = DateUtils.dateOnly(lastDate);
  var initial = DateUtils.dateOnly(initialDate ?? DateTime.now());
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;
  final picked = await _showWheel(
    context,
    title: helpText ?? 'Choisir une date',
    initial: initial,
    builder: (onChanged) => CupertinoDatePicker(
      mode: CupertinoDatePickerMode.date,
      initialDateTime: initial,
      minimumDate: first,
      maximumDate: last,
      onDateTimeChanged: onChanged,
    ),
  );
  return picked == null ? null : DateUtils.dateOnly(picked);
}

/// Choix d'une heure (24 h) par roulettes.
Future<TimeOfDay?> showWheelTime({
  required BuildContext context,
  required TimeOfDay initialTime,
  String? helpText,
}) async {
  final initial = DateTime(2000, 1, 1, initialTime.hour, initialTime.minute);
  final picked = await _showWheel(
    context,
    title: helpText ?? 'Choisir une heure',
    initial: initial,
    builder: (onChanged) => CupertinoDatePicker(
      mode: CupertinoDatePickerMode.time,
      use24hFormat: true,
      initialDateTime: initial,
      onDateTimeChanged: onChanged,
    ),
  );
  return picked == null ? null : TimeOfDay.fromDateTime(picked);
}

Future<DateTime?> _showWheel(
  BuildContext context, {
  required String title,
  required DateTime initial,
  required Widget Function(ValueChanged<DateTime> onChanged) builder,
}) {
  var value = initial;
  return showAppSheet<DateTime>(
    context,
    enableDrag: false,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(sheetContext).textTheme.titleLarge,
          ),
        ),
        SizedBox(height: 216, child: builder((changed) => value = changed)),
        Row(
          spacing: AppSpacing.md,
          children: [
            Expanded(
              child: AppButton(
                label: 'Annuler',
                style: AppButtonStyle.outline,
                expanded: true,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'OK',
                expanded: true,
                onPressed: () => Navigator.of(sheetContext).pop(value),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
