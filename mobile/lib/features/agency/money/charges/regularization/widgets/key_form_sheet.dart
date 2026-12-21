import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../../../../../../core/widgets/app_text_field.dart';
import '../../../../../../core/widgets/form_sheet.dart';
import '../../../widgets/date_field.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../models/charge_key.dart';
import '../services/keys_service.dart';

class const KeyFormResult({
  required final String label,
  required final KeyKind kind,
  required final String validFrom,
  required final List<KeyShareInput> shares,
}) {}

/// Création d'une clé (libellé, type, date d'effet, poids par lot) ou, avec
/// [existing], nouvelle version de cette clé : type et libellé sont figés.
Future<KeyFormResult?> askKeyForm(
  BuildContext context, {
  required List<UnitChoice> units,
  ChargeKey? existing,
}) => showAppSheet<KeyFormResult>(
  context,
  builder: (_) => _KeyFormSheet(units: units, existing: existing),
);

class const _KeyFormSheet({
  required final List<UnitChoice> units,
  required final ChargeKey? existing,
}) extends StatefulWidget {
  @override
  State<_KeyFormSheet> createState() => _KeyFormSheetState();
}

class _KeyFormSheetState() extends State<_KeyFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.existing?.label);
  late KeyKind _kind = widget.existing?.kind ?? KeyKind.tantiemes;
  late final Map<String, TextEditingController> _weights = {
    for (final unit in widget.units)
      unit.id: TextEditingController(
        text:
            widget.existing?.current?.shares
                .where((share) => share.unitId == unit.id)
                .firstOrNull
                ?.weight
                .toString() ??
            '',
      ),
  };
  DateTime? _validFrom;
  String? _dateError;

  @override
  void dispose() {
    _label.dispose();
    for (final controller in _weights.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final valid = _formKey.currentState!.validate();
    final date = _validFrom;
    setState(
      () => _dateError = date == null ? 'Date d’effet obligatoire' : null,
    );
    if (!valid || date == null) return;
    Navigator.of(context).pop(
      KeyFormResult(
        label: _label.text.trim(),
        kind: _kind,
        validFrom: Formatters.isoDate(date),
        shares: _kind.hasWeights
            ? [
                for (final unit in widget.units)
                  KeyShareInput(
                    unit.id,
                    int.parse(_weights[unit.id]!.text.trim()),
                  ),
              ]
            : const [],
      ),
    );
  }

  static String? _weightError(String? value) {
    final weight = int.tryParse(value?.trim() ?? '');
    if (weight == null || weight < 0 || weight > 1000000000) {
      return 'Entier de 0 à 1 000 000 000';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;
    return Form(
      key: _formKey,
      child: FormSheet(
        title: isNew ? 'Nouvelle clé de répartition' : 'Nouvelle version',
        submitLabel: isNew ? 'Créer la clé' : 'Enregistrer la version',
        onSubmit: _submit,
        children: [
          if (isNew) ...[
            AppTextField(
              label: 'Libellé',
              placeholder: 'Ex. Tantièmes d’eau',
              controller: _label,
              maxLength: 120,
              validator: (value) => (value?.trim().length ?? 0) < 2
                  ? 'Libellé de 2 caractères au moins'
                  : null,
            ),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final kind in KeyKind.values)
                  AppChoiceChip(
                    label: kind.label,
                    selected: _kind == kind,
                    onSelected: () => setState(() => _kind = kind),
                  ),
              ],
            ),
          ],
          Text(_kind.hint, style: Theme.of(context).textTheme.bodySmall),
          DateField(
            label: 'Date d’effet',
            value: _validFrom,
            firstDate: DateTime(2000),
            lastDate: DateTime(DateTime.now().year + 5),
            errorText: _dateError,
            onChanged: (value) => setState(() {
              _validFrom = value;
              _dateError = null;
            }),
          ),
          if (_kind.hasWeights)
            for (final unit in widget.units)
              AppTextField(
                label: 'Poids du lot ${unit.reference}',
                placeholder: 'Ex. 250',
                controller: _weights[unit.id]!,
                keyboardType: TextInputType.number,
                validator: _weightError,
              ),
        ],
      ),
    );
  }
}
