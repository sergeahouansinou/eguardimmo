import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../../../../../../core/widgets/key_value_row.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../models/expense_overview.dart';
import 'expense_text.dart';

/// Une facture fournisseur est saisie depuis l'intervention : ici on la lit
/// sans pouvoir la modifier.
Future<void> showSupplierInvoice(
  BuildContext context,
  ExpenseRow row,
) => showAppSheet<void>(
  context,
  builder: (_) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(row.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Facture reçue d’un fournisseur à la suite d’une intervention.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        KeyValueRow(label: 'Date', value: Formatters.dateLong(row.date)),
        if (row.dueOn case final due?)
          KeyValueRow(label: 'Échéance', value: Formatters.dateLong(due)),
        KeyValueRow(
          label: 'État',
          value: row.state.label,
          tone: ExpenseText.stateTone(row.state),
        ),
        KeyValueRow(label: 'Montant', value: row.amount.text, emphasized: true),
        if (row.outstanding case final outstanding?)
          KeyValueRow(
            label: 'Reste à payer',
            value: outstanding.text,
            tone: outstanding.minor > 0 ? PillTone.warning : null,
          ),
        KeyValueRow(label: 'Catégorie', value: row.categoryLabel),
        if (row.propertyName case final property?)
          KeyValueRow(label: 'Bien', value: property),
        if (row.unitReference case final unit?)
          KeyValueRow(label: 'Lot', value: unit),
        if (row.reference case final reference?)
          KeyValueRow(label: 'Référence', value: reference),
        if (row.interventionTitle case final title?)
          KeyValueRow(label: 'Intervention', value: title),
        if (row.recoverable case final recoverable? when !recoverable.isNone)
          KeyValueRow(label: 'Récupérable', value: recoverable.amount.text),
      ],
    ),
  ),
);
