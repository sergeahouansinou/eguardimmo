import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../models/cleaning_lookups.dart';
import '../models/housekeeping_enums.dart';
import '../viewmodels/cleaning_form_viewmodel.dart';
import '../widgets/cleaning_pickers.dart';

/// Planche 114 : nouvelle tâche de ménage.
class const CleaningFormScreen({super.key}) extends StatefulWidget {
  @override
  State<CleaningFormScreen> createState() => _CleaningFormScreenState();
}

class _CleaningFormScreenState() extends State<CleaningFormScreen> {
  final _date = TextEditingController();
  final _notes = TextEditingController();
  final List<TextEditingController> _items = [];

  @override
  void initState() {
    super.initState();
    _date.text = context.read<CleaningFormViewModel>().date;
  }

  @override
  void dispose() {
    _date.dispose();
    _notes.dispose();
    for (final controller in _items) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(CleaningFormViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, 'Tâche créée avec succès');
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored() || null:
        break;
    }
  }

  Future<void> _repeat(CleaningFormViewModel viewModel) async {
    final message = await viewModel.repeatLast();
    if (!mounted) return;
    _date.text = viewModel.date;
    if (message != null) showPlancheToast(context, message, error: true);
  }

  void _addItem(CleaningFormViewModel viewModel) {
    viewModel.addItem();
    setState(() => _items.add(TextEditingController()));
  }

  void _removeItem(CleaningFormViewModel viewModel, int index) {
    viewModel.removeItem(index);
    setState(() => _items.removeAt(index).dispose());
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CleaningFormViewModel>();
    final missing = viewModel.missingCount;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Nouvelle tâche'),
      dock: PlancheDock(
        lead: missing > 0
            ? PlancheDockCounter(
                value: '$missing',
                label: missing > 1 ? 'champs requis' : 'champ requis',
              )
            : null,
        primary: PlancheDockButton.primary(
          label: 'Créer la tâche',
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _submit(viewModel),
        ),
      ),
      body: PlanningBody<CleaningLookups>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, lookups) => PlancheScroll(
          hasDock: true,
          children: [
            PlancheExpressBar(
              items: [
                PlancheExpressItem(
                  icon: PlancheIcons.refresh,
                  label: 'Refaire',
                  onTap: () => _repeat(viewModel),
                ),
              ],
              message: viewModel.expressMessage,
              onUndo: viewModel.expressMessage == null
                  ? null
                  : () {
                      viewModel.undoExpress();
                      _date.text = viewModel.date;
                    },
            ),
            const PlancheSectionHeader(title: 'Propriété'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Propriété',
                  required: true,
                  error: viewModel.propertyError,
                  child: PlancheSelectField(
                    value: viewModel.property == null
                        ? null
                        : '${viewModel.property!.name} · ${viewModel.property!.city}',
                    placeholder: 'Sélectionner une propriété',
                    semanticLabel: 'Propriété',
                    invalid: viewModel.propertyError != null,
                    onTap: () async {
                      final picked = await pickProperty(
                        context,
                        lookups.properties,
                        viewModel.property,
                      );
                      if (picked != null) {
                        await viewModel.selectProperty(picked);
                      }
                    },
                  ),
                ),
                if (viewModel.units.isNotEmpty || viewModel.unitsError != null)
                  PlancheField(
                    label: 'Unité (optionnel)',
                    error: viewModel.unitsError,
                    child: PlancheSelectField(
                      value: viewModel.unit?.reference,
                      placeholder: 'Aucune unité spécifique',
                      semanticLabel: 'Unité',
                      onTap: () async {
                        final choice = await pickUnit(
                          context,
                          viewModel.units,
                          viewModel.unit,
                        );
                        if (choice != null) viewModel.selectUnit(choice.unit);
                      },
                    ),
                  ),
              ],
            ),
            const PlancheSectionHeader(title: 'Type de tâche'),
            PlancheChipRow(
              wrap: true,
              chips: [
                for (final type in CleaningType.values)
                  PlancheChip(
                    label: type.shortLabel,
                    selected: viewModel.type == type,
                    onTap: () => viewModel.setType(type),
                  ),
              ],
            ),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Priorité',
                  stacked: true,
                  child: PlancheSegments<CleaningPriority>(
                    semanticLabel: 'Priorité',
                    selected: viewModel.priority,
                    onSelected: viewModel.setPriority,
                    options: [
                      for (final priority in CleaningPriority.values)
                        (priority, priority.label),
                    ],
                  ),
                ),
              ],
            ),
            const PlancheSectionHeader(title: 'Planification'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Date planifiée',
                  required: true,
                  error: viewModel.dateError,
                  child: PlancheTextInput(
                    controller: _date,
                    hint: 'jj/mm/aaaa',
                    semanticLabel: 'Date planifiée',
                    keyboardType: TextInputType.number,
                    invalid: viewModel.dateError != null,
                    onChanged: viewModel.setDate,
                  ),
                ),
                PlancheField(
                  label: 'Assigner à (optionnel)',
                  child: PlancheSelectField(
                    value: viewModel.assignee?.name,
                    placeholder: 'Non assigné',
                    semanticLabel: 'Assigner à',
                    onTap: () async {
                      final choice = await pickAssignee(
                        context,
                        lookups.assignees,
                        viewModel.assignee,
                      );
                      if (choice != null) viewModel.setAssignee(choice.member);
                    },
                  ),
                ),
              ],
            ),
            const PlancheSectionHeader(title: 'Checklist (optionnel)'),
            for (var i = 0; i < _items.length; i++)
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: PlancheTextInput(
                      controller: _items[i],
                      boxed: true,
                      hint: 'Élément ${i + 1}',
                      semanticLabel: 'Élément ${i + 1}',
                      maxLength: 120,
                      onChanged: (value) => viewModel.setItem(i, value),
                    ),
                  ),
                  PlancheHeaderAction(
                    icon: PlancheIcons.trash,
                    tooltip: 'Retirer l’élément ${i + 1}',
                    onPressed: () => _removeItem(viewModel, i),
                  ),
                ],
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: PlancheTextButton(
                label: 'Ajouter un élément',
                icon: PlancheIcons.plus,
                onPressed: () => _addItem(viewModel),
              ),
            ),
            const PlancheSectionHeader(title: 'Notes'),
            PlancheTextInput(
              controller: _notes,
              boxed: true,
              maxLines: 4,
              maxLength: 1000,
              hint: 'Instructions supplémentaires…',
              semanticLabel: 'Notes',
              onChanged: viewModel.setNotes,
            ),
          ],
        ),
      ),
    );
  }
}
