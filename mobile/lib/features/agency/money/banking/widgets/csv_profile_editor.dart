import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../models/csv_profile.dart';

/// Saisie du profil de lecture CSV : état des champs, lecture et contrôles
/// locaux de présence ; le serveur reste juge de la validité.
class CsvProfileEditorController([final CsvProfile? initial])
    extends ChangeNotifier {
  late bool enabled = initial != null;
  late String delimiter = initial?.delimiter ?? ';';
  late String? encoding = initial?.encoding ?? 'UTF-8';
  late bool hasHeader = initial?.hasHeader ?? true;
  late String dateFormat = initial?.dateFormat ?? 'd/m/Y';
  late String decimalSeparator = initial?.decimalSeparator ?? ',';
  late String thousands = initial?.thousandsSeparator ?? '';
  late bool splitAmounts =
      (initial?.columns.containsKey('credit') ?? false) &&
      !(initial?.columns.containsKey('amount') ?? false);

  final Map<String, TextEditingController> columns = {
    for (final key in [
      ...CsvProfile.requiredColumns.keys,
      ...CsvProfile.amountColumns.keys,
      ...CsvProfile.optionalColumns.keys,
    ])
      key: TextEditingController(),
  };

  this {
    for (final entry
        in (initial?.columns ?? const <String, String>{}).entries) {
      columns[entry.key]?.text = entry.value;
    }
  }

  void update(void Function() change) {
    change();
    notifyListeners();
  }

  String? validate() {
    if (!enabled) return null;
    for (final key in CsvProfile.requiredColumns.keys) {
      if (columns[key]!.text.trim().isEmpty) {
        return 'Indiquez la colonne « ${CsvProfile.requiredColumns[key]} ».';
      }
    }
    final amountKeys = splitAmounts ? ['credit', 'debit'] : ['amount'];
    for (final key in amountKeys) {
      if (columns[key]!.text.trim().isEmpty) {
        return 'Indiquez la colonne « ${CsvProfile.amountColumns[key]} ».';
      }
    }
    return null;
  }

  CsvProfile? read() {
    if (!enabled) return null;
    final used = {
      ...CsvProfile.requiredColumns.keys,
      ...CsvProfile.optionalColumns.keys,
      ...(splitAmounts ? ['credit', 'debit'] : ['amount']),
    };
    return CsvProfile(
      delimiter: delimiter,
      encoding: encoding,
      hasHeader: hasHeader,
      dateFormat: dateFormat,
      decimalSeparator: decimalSeparator,
      thousandsSeparator: thousands,
      columns: {
        for (final key in used)
          if (columns[key]!.text.trim().isNotEmpty) key: columns[key]!.text,
      },
    );
  }

  @override
  void dispose() {
    for (final controller in columns.values) {
      controller.dispose();
    }
    super.dispose();
  }
}

class const CsvProfileEditor({
  super.key,
  required final CsvProfileEditorController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final theme = Theme.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Importer les relevés au format CSV'),
            subtitle: const Text(
              'Décrit les colonnes du fichier de votre banque.',
            ),
            value: controller.enabled,
            onChanged: (value) =>
                controller.update(() => controller.enabled = value),
          ),
          if (controller.enabled) ...[
            _Choice(
              label: 'Séparateur de colonnes',
              options: CsvProfile.delimiters,
              value: controller.delimiter,
              onChanged: (value) =>
                  controller.update(() => controller.delimiter = value),
            ),
            _Choice(
              label: 'Format des dates',
              options: {for (final f in CsvProfile.dateFormats) f: f},
              value: controller.dateFormat,
              onChanged: (value) =>
                  controller.update(() => controller.dateFormat = value),
            ),
            _Choice(
              label: 'Séparateur décimal',
              options: const {',': 'Virgule', '.': 'Point'},
              value: controller.decimalSeparator,
              onChanged: (value) =>
                  controller.update(() => controller.decimalSeparator = value),
            ),
            _Choice(
              label: 'Séparateur de milliers',
              options: const {
                '': 'Aucun',
                ' ': 'Espace',
                '.': 'Point',
                ',': 'Virgule',
              },
              value: controller.thousands,
              onChanged: (value) =>
                  controller.update(() => controller.thousands = value),
            ),
            _Choice(
              label: 'Encodage',
              options: {for (final e in CsvProfile.encodings) e: e},
              value: controller.encoding ?? 'UTF-8',
              onChanged: (value) =>
                  controller.update(() => controller.encoding = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('La première ligne est un en-tête'),
              value: controller.hasHeader,
              onChanged: (value) =>
                  controller.update(() => controller.hasHeader = value),
            ),
            Text(
              'Colonnes : nom de l’en-tête ou numéro de colonne (1, 2, 3…).',
              style: theme.textTheme.bodySmall,
            ),
            for (final entry in CsvProfile.requiredColumns.entries)
              _Column(
                controller: controller,
                column: entry.key,
                label: entry.value,
              ),
            _Choice(
              label: 'Montants',
              options: const {
                'signed': 'Une colonne signée',
                'split': 'Crédit et débit',
              },
              value: controller.splitAmounts ? 'split' : 'signed',
              onChanged: (value) => controller.update(
                () => controller.splitAmounts = value == 'split',
              ),
            ),
            for (final key
                in controller.splitAmounts
                    ? const ['credit', 'debit']
                    : const ['amount'])
              _Column(
                controller: controller,
                column: key,
                label: CsvProfile.amountColumns[key]!,
              ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Colonnes facultatives'),
              children: [
                for (final entry in CsvProfile.optionalColumns.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _Column(
                      controller: controller,
                      column: entry.key,
                      label: entry.value,
                    ),
                  ),
              ],
            ),
          ],
        ],
      );
    },
  );
}

class const _Column({
  required final CsvProfileEditorController controller,
  required final String column,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppTextField(
    label: label,
    placeholder: 'Ex. Date ou 1',
    controller: controller.columns[column]!,
  );
}

class const _Choice({
  required final String label,
  required final Map<String, String> options,
  required final String value,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      ChoiceWrap(
        children: [
          for (final entry in options.entries)
            AppChoiceChip(
              label: entry.value,
              selected: entry.key == value,
              onSelected: () => onChanged(entry.key),
            ),
        ],
      ),
    ],
  );
}
