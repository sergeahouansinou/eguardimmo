import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_fields.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import 'sheet_parts.dart';

const _durations = [12, 24, 36];

/// « Renouveler le mandat » : durée proposée, fin actuelle et nouvelle fin.
class const RenewSheet({
  super.key,
  required final DateTime currentEnd,
  required final int suggestedMonths,
  required final Future<WriteResult> Function(int months) onSubmit,
}) extends StatefulWidget {
  @override
  State<RenewSheet> createState() => _RenewSheetState();
}

class _RenewSheetState() extends State<RenewSheet> {
  late int _months = _durations.contains(widget.suggestedMonths)
      ? widget.suggestedMonths
      : 12;
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onSubmit(_months);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
      case WriteIgnored():
        setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final newEnd = addMonthsClamped(widget.currentEnd, _months);
    return MandateSheet(
      title: 'Renouveler le mandat',
      confirmLabel: 'Renouveler',
      busy: _busy,
      onConfirm: _submit,
      children: [
        KitFieldGroup(
          children: [
            KitFieldColumn(
              label: 'Durée du renouvellement',
              child: KitSegments<int>(
                label: 'Durée du renouvellement',
                options: [
                  for (final months in _durations) (months, '$months mois'),
                ],
                selected: _months,
                onSelected: (months) => setState(() => _months = months),
              ),
            ),
          ],
        ),
        Column(
          children: [
            SheetKeyValue(
              label: 'Fin actuelle',
              value: MandateText.day(widget.currentEnd),
            ),
            SheetKeyValue(
              label: 'Nouvelle fin',
              value: MandateText.day(newEnd),
              bold: true,
              last: true,
            ),
          ],
        ),
        if (_error case final message?) Text(message, style: KitText.error),
      ],
    );
  }
}
