import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../inspections/widgets/inspection_mic_button.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../models/incident.dart';
import '../viewmodels/incident_form_viewmodel.dart';
import '../widgets/incident_sheets.dart';

/// Planche 117 : signalement d'un incident sur un élément d'inspection.
class const IncidentFormScreen({super.key}) extends StatefulWidget {
  @override
  State<IncidentFormScreen> createState() => _IncidentFormScreenState();
}

class _IncidentFormScreenState() extends State<IncidentFormScreen> {
  final _description = TextEditingController();

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit(IncidentFormViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, 'Incident signalé avec succès');
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored() || null:
        break;
    }
  }

  Future<void> _repeat(IncidentFormViewModel viewModel) async {
    final message = await viewModel.repeatLast();
    if (!mounted || message == null) return;
    showPlancheToast(context, message, error: true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<IncidentFormViewModel>();
    final missing = viewModel.missingCount;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Signaler un incident'),
      dock: PlancheDock(
        lead: missing > 0
            ? PlancheDockCounter(
                value: '$missing',
                label: missing > 1 ? 'champs requis' : 'champ requis',
              )
            : null,
        primary: PlancheDockButton.primary(
          label: 'Signaler l’incident',
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _submit(viewModel),
        ),
      ),
      body: PlanningBody<List<InspectionElement>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, elements) => PlancheScroll(
          hasDock: true,
          children: [
            PlancheExpressBar(
              items: [
                PlancheExpressItem(
                  icon: PlancheIcons.mic,
                  label: 'Dicter',
                  onTap: () => showPlancheToast(context, dictationHint),
                ),
                PlancheExpressItem(
                  icon: PlancheIcons.refresh,
                  label: 'Dernier',
                  onTap: () => _repeat(viewModel),
                ),
              ],
              message: viewModel.expressMessage,
              onUndo: viewModel.expressMessage == null
                  ? null
                  : viewModel.undoExpress,
            ),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Élément d’inspection',
                  required: true,
                  error: viewModel.elementError,
                  child: PlancheSelectField(
                    value: viewModel.element?.label,
                    placeholder: 'Sélectionner un élément',
                    icon: PlancheIcons.box,
                    semanticLabel: 'Élément d’inspection',
                    invalid: viewModel.elementError != null,
                    onTap: () async {
                      final picked = await showElementSheet(
                        context,
                        elements,
                        viewModel.element,
                      );
                      if (picked != null) viewModel.selectElement(picked);
                    },
                  ),
                ),
                PlancheField(
                  label: 'Priorité',
                  required: true,
                  error: viewModel.priorityError,
                  child: PlancheSelectField(
                    value: viewModel.priority?.label,
                    placeholder: 'Niveau de priorité',
                    icon: PlancheIcons.flagFill,
                    iconColor: viewModel.priority?.flag,
                    semanticLabel: 'Priorité',
                    invalid: viewModel.priorityError != null,
                    onTap: () async {
                      final picked = await showPrioritySheet(
                        context,
                        viewModel.priority,
                      );
                      if (picked != null) viewModel.selectPriority(picked);
                    },
                  ),
                ),
                PlancheField(
                  label: 'Description',
                  required: true,
                  stacked: true,
                  error: viewModel.descriptionError,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      PlancheTextInput(
                        controller: _description,
                        boxed: true,
                        maxLines: 4,
                        maxLength: 1000,
                        hint: 'Décrivez le problème en détail…',
                        semanticLabel: 'Description',
                        invalid: viewModel.descriptionError != null,
                        onChanged: viewModel.setDescription,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: PlancheTextButton(
                          label: 'Dicter',
                          icon: PlancheIcons.mic,
                          onPressed: () =>
                              showPlancheToast(context, dictationHint),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const PlancheNote(
              text: 'Un incident peut être converti en intervention de maintenance depuis sa fiche.',
            ),
          ],
        ),
      ),
    );
  }
}
