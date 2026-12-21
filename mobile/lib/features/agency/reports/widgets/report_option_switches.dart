import 'package:flutter/material.dart';

import '../models/report_enums.dart';

class const ReportOptionSwitches({
  super.key,
  required final ReportOptions options,
  required final bool notify,
  required final ValueChanged<ReportOptions> onOptions,
  required final ValueChanged<bool> onNotify,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      _Option(
        label: 'Papier à en-tête',
        value: options.letterhead,
        onChanged: (value) => onOptions(options.copyWith(letterhead: value)),
      ),
      _Option(
        label: 'Détail des relances',
        value: options.reminderDetail,
        onChanged: (value) =>
            onOptions(options.copyWith(reminderDetail: value)),
      ),
      _Option(
        label: 'Quittances jointes',
        value: options.receiptsAttached,
        onChanged: (value) =>
            onOptions(options.copyWith(receiptsAttached: value)),
      ),
      _Option(
        label: 'Prévenir le mandant à la publication',
        value: notify,
        onChanged: onNotify,
      ),
    ],
  );
}

class const _Option({
  required final String label,
  required final bool value,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CheckboxListTile(
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    value: value,
    onChanged: (checked) => onChanged(checked ?? false),
    title: Text(label),
  );
}
