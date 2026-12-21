import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../widgets/date_field.dart';
import '../../common/models/charges_choices.dart';
import '../../regularization/widgets/select_field.dart';

typedef ExportRequest = ({DateTime from, DateTime lastDay, String? propertyId});

Future<ExportRequest?> showExportSheet(
  BuildContext context, {
  required List<PropertyChoice> properties,
  required DateTime today,
}) => showAppSheet<ExportRequest>(
  context,
  builder: (_) => _ExportForm(properties: properties, today: today),
);

class const _ExportForm({
  required final List<PropertyChoice> properties,
  required final DateTime today,
}) extends StatefulWidget {
  @override
  State<_ExportForm> createState() => _ExportFormState();
}

class _ExportFormState() extends State<_ExportForm> {
  late DateTime? _from = DateTime(widget.today.year);
  late DateTime? _last = widget.today;
  String? _propertyId;
  String? _error;

  void _submit() {
    final from = _from;
    final last = _last;
    if (from == null || last == null) {
      setState(() => _error = 'Choisissez les deux dates.');
      return;
    }
    if (last.isBefore(from)) {
      setState(() => _error = 'Le dernier jour précède le premier jour.');
      return;
    }
    Navigator.of(context)
        .pop((from: from, lastDay: last, propertyId: _propertyId));
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Text(
          'Exporter les dépenses (CSV)',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        DateField(
          label: 'Premier jour',
          value: _from,
          onChanged: (value) => setState(() => _from = value),
        ),
        DateField(
          label: 'Dernier jour',
          value: _last,
          onChanged: (value) => setState(() => _last = value),
        ),
        if (widget.properties.length > 1)
          SelectField<String>(
            label: 'Bien',
            value: _propertyId,
            emptyLabel: 'Tous les biens',
            options: [for (final p in widget.properties) (p.id, p.name)],
            onChanged: (value) => setState(() => _propertyId = value),
          ),
        if (_error case final message?) InlineMessage(message: message),
        AppButton(label: 'Exporter', expanded: true, onPressed: _submit),
      ],
    ),
  );
}
