import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../inspections/widgets/inspection_mic_button.dart';
import '../../maintenance/models/form_references.dart';
import '../../maintenance/services/maintenance_catalog_service.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_commands.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../viewmodels/request_form_viewmodel.dart';
import '../widgets/request_pickers.dart';

/// Planche 121 : nouvelle demande de service saisie par l'équipe.
class const RequestFormScreen({super.key, required final String organization})
    extends StatefulWidget {
  @override
  State<RequestFormScreen> createState() => _RequestFormScreenState();
}

class _RequestFormScreenState() extends State<RequestFormScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _room = TextEditingController();
  final _availability = TextEditingController();
  bool _more = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _room.dispose();
    _availability.dispose();
    super.dispose();
  }

  Future<void> _submit(RequestFormViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, 'Demande créée avec succès');
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored() || null:
        break;
    }
  }

  Future<void> _repeat(
    RequestFormViewModel viewModel,
    List<NatureTerm> natures,
  ) async {
    final message = await viewModel.repeatLast(natures);
    if (!mounted || message == null) return;
    showPlancheToast(context, message, error: true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RequestFormViewModel>();
    final missing = viewModel.missingCount;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Nouvelle demande'),
      dock: PlancheDock(
        lead: missing > 0
            ? PlancheDockCounter(
                value: '$missing',
                label: missing > 1 ? 'champs requis' : 'champ requis',
              )
            : null,
        primary: PlancheDockButton.primary(
          label: 'Créer la demande',
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _submit(viewModel),
        ),
      ),
      body: PlanningBody<List<NatureTerm>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, natures) => PlancheScroll(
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
                  icon: PlancheIcons.document,
                  label: 'Dernière demande',
                  onTap: () => _repeat(viewModel, natures),
                ),
              ],
              message: viewModel.expressMessage,
              onUndo: viewModel.expressMessage == null
                  ? null
                  : viewModel.undoExpress,
            ),
            const PlancheSectionHeader(title: 'Lot concerné'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Lot',
                  required: true,
                  error: viewModel.unitError,
                  child: PlancheSelectField(
                    value: viewModel.unit?.title,
                    placeholder: 'Choisir un lot',
                    icon: PlancheIcons.building,
                    semanticLabel: 'Lot',
                    invalid: viewModel.unitError != null,
                    onTap: () async {
                      final picked = await pickUnit(
                        context,
                        context.read<MaintenanceCatalogService>(),
                        widget.organization,
                        viewModel.unit,
                      );
                      if (picked != null) await viewModel.chooseUnit(picked);
                    },
                  ),
                ),
                PlancheSwitchRow(
                  label: 'Partie commune',
                  value: viewModel.commonArea,
                  onChanged: (_) => viewModel.toggleCommonArea(),
                ),
              ],
            ),
            if (viewModel.contextFailure != null)
              PlancheNote(
                text: viewModel.contextFailure!,
                icon: PlancheIcons.warning,
                color: PlancheColors.error,
              ),
            const PlancheSectionHeader(title: 'Classification'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Nature',
                  required: true,
                  error: viewModel.natureError,
                  child: PlancheSelectField(
                    value: viewModel.nature?.label,
                    placeholder: 'Choisir une nature',
                    icon: PlancheIcons.tag,
                    semanticLabel: 'Nature',
                    invalid: viewModel.natureError != null,
                    onTap: () async {
                      final picked = await pickNature(
                        context,
                        natures,
                        viewModel.nature,
                      );
                      if (picked != null) viewModel.chooseNature(picked);
                    },
                  ),
                ),
                PlancheField(
                  label: 'Priorité',
                  required: true,
                  stacked: true,
                  child: PlancheSegments<InterventionPriority>(
                    semanticLabel: 'Priorité',
                    selected: viewModel.priority,
                    onSelected: viewModel.setPriority,
                    options: [
                      for (final priority in InterventionPriority.values)
                        (priority, priority.label),
                    ],
                  ),
                ),
                PlancheField(
                  label: 'Urgence signalée',
                  stacked: true,
                  child: PlancheSegments<ReportedUrgency>(
                    semanticLabel: 'Urgence signalée',
                    selected: viewModel.urgency,
                    onSelected: viewModel.setUrgency,
                    options: [
                      for (final urgency in ReportedUrgency.values)
                        (urgency, urgency.label),
                    ],
                  ),
                ),
              ],
            ),
            const PlancheSectionHeader(title: 'Demande'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Titre',
                  required: true,
                  error: viewModel.titleError,
                  child: PlancheTextInput(
                    controller: _title,
                    hint: 'Ex. Fuite sous l’évier',
                    semanticLabel: 'Titre',
                    maxLength: 120,
                    invalid: viewModel.titleError != null,
                    onChanged: viewModel.setTitle,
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
                if (_more) ...[
                  PlancheField(
                    label: 'Pièce concernée',
                    child: PlancheTextInput(
                      controller: _room,
                      hint: 'Ex. Cuisine',
                      semanticLabel: 'Pièce concernée',
                      maxLength: 80,
                      onChanged: viewModel.setRoom,
                    ),
                  ),
                  PlancheField(
                    label: 'Disponibilités du locataire',
                    child: PlancheTextInput(
                      controller: _availability,
                      hint: 'Ex. Soirs après 18 h',
                      semanticLabel: 'Disponibilités du locataire',
                      maxLength: 200,
                      onChanged: viewModel.setAvailability,
                    ),
                  ),
                ],
              ],
            ),
            if (!_more)
              PlancheMoreRow(
                label: 'Ajouter des détails · 2 champs facultatifs',
                onTap: () => setState(() => _more = true),
              ),
            const PlancheNote(
              text: 'Le mandat de gestion du lot est retrouvé automatiquement. La demande est créée par l’équipe.',
            ),
          ],
        ),
      ),
    );
  }
}
