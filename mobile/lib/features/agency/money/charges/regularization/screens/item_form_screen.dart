import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../../core/widgets/app_text_field.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../money_route_names.dart';
import '../../common/models/charges_choices.dart';
import '../models/exercise_input.dart';
import '../models/items_editor_data.dart';
import '../widgets/select_field.dart';
import '../widgets/source_tile.dart';

/// Résultat « supprimer ce poste » de la fiche d'un poste existant.
class const ItemFormDelete();

/// Un poste de charges : libellé, rubrique, cible (clé ou lot), dépenses
/// sources avec montant retenu facultatif, relevés si la clé est de
/// consommation. Renvoie le poste saisi, sans rien envoyer au serveur.
class const ItemFormScreen({
  super.key,
  required final ItemsEditorData data,
  required final String currency,
  required final List<TermChoice> rubrics,
  final ItemDraft? initial,
}) extends StatefulWidget {
  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState() extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.initial?.label);
  late String? _rubric = widget.initial?.rubric;
  late bool _byKey = widget.initial?.unitId == null;
  late String? _keyId = widget.initial?.keyId;
  late String? _unitId = widget.initial?.unitId;
  final Map<String, TextEditingController> _amounts = {};
  final Map<String, TextEditingController> _quantities = {};
  late final Set<String> _selected = {
    for (final source in widget.initial?.sources ?? const <SourceDraft>[])
      source.id,
  };
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final source in widget.initial?.sources ?? const <SourceDraft>[]) {
      _amounts[source.id] = TextEditingController(text: source.amountText);
    }
    final consumptions = widget.initial?.consumptions ?? const {};
    for (final unit in widget.data.units) {
      _quantities[unit.id] = TextEditingController(
        text: consumptions[unit.id] ?? '',
      );
    }
  }

  @override
  void dispose() {
    _label.dispose();
    for (final controller in [..._amounts.values, ..._quantities.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _amountOf(String id) =>
      _amounts.putIfAbsent(id, TextEditingController.new);

  bool get _consumption => _byKey && widget.data.isConsumption(_keyId);

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_rubric == null) {
      setState(() => _error = 'Choisissez une rubrique.');
      return;
    }
    if (_byKey ? _keyId == null : _unitId == null) {
      setState(() => _error = 'Choisissez une clé ou un lot.');
      return;
    }
    if (_selected.isEmpty) {
      setState(() => _error = 'Choisissez au moins une dépense source.');
      return;
    }
    Navigator.of(context).pop(
      ItemDraft(
        label: _label.text.trim(),
        rubric: _rubric!,
        keyId: _byKey ? _keyId : null,
        unitId: _byKey ? null : _unitId,
        sources: [
          for (final expense in widget.data.expenses)
            if (_selected.contains(expense.id))
              SourceDraft(
                expense.id,
                amountText: _amountOf(expense.id).text.trim(),
              ),
        ],
        consumptions: _consumption
            ? {
                for (final unit in widget.data.units)
                  unit.id: _quantities[unit.id]!.text.trim(),
              }
            : const {},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final keys = [
      for (final key in data.keys)
        if (!key.archived || key.id == _keyId) key,
    ];
    return SubPageScaffold(
      title: widget.initial == null ? 'Nouveau poste' : 'Poste de charges',
      fallbackRoute: MoneyRoutes.exercises,
      footer: AppButton(
        label: 'Valider le poste',
        expanded: true,
        onPressed: _submit,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            if (_error case final message?) ...[
              InlineMessage(message: message),
              const SizedBox(height: AppSpacing.md),
            ],
            AppTextField(
              label: 'Libellé',
              placeholder: 'Ex. Eau froide',
              controller: _label,
              maxLength: 120,
              validator: (value) => (value?.trim().isEmpty ?? true)
                  ? 'Libellé obligatoire'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            SelectField<String>(
              label: 'Rubrique',
              value: _rubric,
              options: [for (final r in widget.rubrics) (r.key, r.label)],
              onChanged: (value) => setState(() => _rubric = value),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Répartition', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                AppChoiceChip(
                  label: 'Clé de répartition',
                  selected: _byKey,
                  onSelected: () => setState(() => _byKey = true),
                ),
                AppChoiceChip(
                  label: 'Un seul lot',
                  selected: !_byKey,
                  onSelected: () => setState(() => _byKey = false),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_byKey)
              keys.isEmpty
                  ? const InlineMessage(
                      message: 'Ce bien n’a pas encore de clé de répartition : créez-en une depuis « Clés du bien ».',
                    )
                  : SelectField<String>(
                      label: 'Clé',
                      value: _keyId,
                      options: [
                        for (final key in keys)
                          (key.id, '${key.label} · ${key.kind.label}'),
                      ],
                      onChanged: (value) => setState(() => _keyId = value),
                    )
            else
              SelectField<String>(
                label: 'Lot',
                value: _unitId,
                options: [for (final u in data.units) (u.id, u.reference)],
                onChanged: (value) => setState(() => _unitId = value),
              ),
            if (_consumption) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Quantités consommées',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final unit in data.units) ...[
                AppTextField(
                  label: 'Lot ${unit.reference}',
                  placeholder: 'Ex. 12,5',
                  controller: _quantities[unit.id]!,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) =>
                      QuantityParser.parseMilli(value ?? '') == null
                      ? 'Quantité positive, trois décimales au plus'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Dépenses sources',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (data.expenses.isEmpty)
              const InlineMessage(
                message: 'Aucune dépense enregistrée récupérable sur ce bien : enregistrez d’abord les dépenses de l’exercice.',
                tone: PillTone.info,
              ),
            for (final expense in data.expenses)
              SourceTile(
                expense: expense,
                currency: widget.currency,
                selected: _selected.contains(expense.id),
                amount: _amountOf(expense.id),
                onChanged: (value) => setState(() {
                  value
                      ? _selected.add(expense.id)
                      : _selected.remove(expense.id);
                }),
              ),
            if (widget.initial != null) ...[
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Supprimer ce poste',
                style: AppButtonStyle.dangerOutline,
                expanded: true,
                onPressed: () =>
                    Navigator.of(context).pop(const ItemFormDelete()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
