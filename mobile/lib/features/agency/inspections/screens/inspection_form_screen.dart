import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../planning/models/date_input.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection.dart';
import '../models/inspection_lease.dart';
import '../viewmodels/inspection_form_viewmodel.dart';
import '../widgets/inspection_mic_button.dart';
import '../widgets/inspection_pickers.dart';
import '../widgets/inspection_textarea.dart';
import '../widgets/weighted_segments.dart';

/// Planche 106 : nouvel état des lieux (brouillon sur un bail).
class const InspectionFormScreen({super.key}) extends StatefulWidget {
  @override
  State<InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState() extends State<InspectionFormScreen> {
  final _date = TextEditingController();
  final _notes = TextEditingController();
  final _notesFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _date.text = context.read<InspectionFormViewModel>().date;
  }

  @override
  void dispose() {
    _date.dispose();
    _notes.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  Future<void> _submit(InspectionFormViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, 'État des lieux créé');
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored() || null:
        break;
    }
  }

  void _syncDate(InspectionFormViewModel viewModel) {
    _date.text = viewModel.date;
  }

  void _dictate() {
    _notesFocus.requestFocus();
    showPlancheToast(context, dictationHint);
  }

  Future<void> _today(InspectionFormViewModel viewModel) async {
    final message = viewModel.todayEntry();
    _syncDate(viewModel);
    if (message != null) showPlancheToast(context, message, error: true);
  }

  Future<void> _fromEntry(InspectionFormViewModel viewModel) async {
    final message = await viewModel.exitFromEntry();
    if (!mounted) return;
    _syncDate(viewModel);
    if (message != null) showPlancheToast(context, message, error: true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionFormViewModel>();
    final missing = viewModel.missingCount;
    final lease = viewModel.lease;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Nouvel état des lieux'),
      dock: PlancheDock(
        lead: missing > 0
            ? PlancheDockCounter(
                value: '$missing',
                label: missing > 1 ? 'champs requis' : 'champ requis',
              )
            : null,
        primary: PlancheDockButton.primary(
          label: 'Créer l’état des lieux',
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _submit(viewModel),
        ),
      ),
      body: PlanningBody<List<InspectionLease>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, leases) => PlancheScroll(
          hasDock: true,
          children: [
            PlancheExpressBar(
              items: [
                PlancheExpressItem(
                  icon: PlancheIcons.time,
                  label: 'Entrée du jour',
                  onTap: () => _today(viewModel),
                ),
                PlancheExpressItem(
                  icon: PlancheIcons.copy,
                  label: 'Depuis l’entrée',
                  onTap: () => _fromEntry(viewModel),
                ),
                PlancheExpressItem(
                  icon: PlancheIcons.mic,
                  label: 'Dicter',
                  onTap: _dictate,
                ),
              ],
              message: viewModel.expressMessage,
              onUndo: viewModel.expressMessage == null
                  ? null
                  : () {
                      viewModel.undoExpress();
                      _syncDate(viewModel);
                    },
            ),
            const PlancheSectionHeader(title: 'Type'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Type d’état des lieux',
                  required: true,
                  child: PlancheSelectField(
                    value: viewModel.kind == InspectionKind.entry
                        ? 'État des lieux d’entrée'
                        : 'État des lieux de sortie',
                    semanticLabel: 'Type d’état des lieux',
                    onTap: () async {
                      final picked = await pickInspectionKind(
                        context,
                        viewModel.kind,
                      );
                      if (picked != null) viewModel.setKind(picked);
                    },
                  ),
                ),
              ],
            ),
            const PlancheSectionHeader(title: 'Bail concerné'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Bail',
                  required: true,
                  error: viewModel.leaseError,
                  child: PlancheSelectField(
                    value: lease == null
                        ? null
                        : '${lease.tenantsLabel} · ${lease.title}',
                    placeholder: 'Sélectionner un bail',
                    semanticLabel: 'Bail',
                    invalid: viewModel.leaseError != null,
                    onTap: () async {
                      final picked = await pickInspectionLease(
                        context,
                        leases,
                        lease,
                      );
                      if (picked != null) viewModel.selectLease(picked);
                    },
                  ),
                ),
              ],
            ),
            if (lease != null) _LeaseCard(lease),
            const PlancheSectionHeader(title: 'Réalisation'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Date de réalisation',
                  required: true,
                  error: viewModel.dateError,
                  child: PlancheTextInput(
                    controller: _date,
                    hint: 'jj/mm/aaaa',
                    semanticLabel: 'Date de réalisation',
                    keyboardType: TextInputType.number,
                    inputFormatters: [DateSlashFormatter()],
                    invalid: viewModel.dateError != null,
                    onChanged: viewModel.setDate,
                  ),
                ),
                PlancheField(
                  label: 'Réalisé par',
                  required: true,
                  stacked: true,
                  child: WeightedSegments<InspectionPerformer>(
                    semanticLabel: 'Réalisé par',
                    selected: viewModel.performer,
                    onSelected: viewModel.setPerformer,
                    options: [
                      for (final (performer, weight) in [
                        (InspectionPerformer.parties, 1.0),
                        (InspectionPerformer.agent, 1.0),
                        (InspectionPerformer.bailiff, 1.8),
                      ])
                        (performer, performer.label, weight),
                    ],
                  ),
                ),
                if (viewModel.kind == InspectionKind.exit)
                  PlancheField(
                    label: 'Sortie conforme à l’entrée',
                    stacked: true,
                    child: PlancheSegments<ExitConformity>(
                      semanticLabel: 'Sortie conforme à l’entrée',
                      selected: viewModel.exitMatches,
                      onSelected: viewModel.setExitMatches,
                      options: [
                        for (final value in ExitConformity.values)
                          (value, value.label),
                      ],
                    ),
                  ),
              ],
            ),
            const PlancheSectionHeader(title: 'Détails'),
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Notes',
                  stacked: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Expanded(
                        child: InspectionTextarea(
                          controller: _notes,
                          focusNode: _notesFocus,
                          hint: 'Observations, remarques…',
                          semanticLabel: 'Notes',
                          maxLength: 2000,
                          onChanged: viewModel.setNotes,
                        ),
                      ),
                      InspectionMicButton(
                        tooltip: 'Dicter les notes',
                        onPressed: _dictate,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const PlancheNote(
              text:
                  'L’état des lieux est enregistré sur le bail. Il reste '
                  'modifiable tant qu’il n’est pas publié au locataire.',
              icon: PlancheIcons.info,
            ),
          ],
        ),
      ),
    );
  }
}

class const _LeaseCard(final InspectionLease lease) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    boxed: true,
    padding: const EdgeInsets.all(10),
    child: Row(
      spacing: 10,
      children: [
        const PlancheThumb(size: 48),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                lease.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t1,
              ),
              Text(
                lease.address?.oneLine ?? lease.reference,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t2,
              ),
              leaseStateBadge(lease),
            ],
          ),
        ),
      ],
    ),
  );
}
