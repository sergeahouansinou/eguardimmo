import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../capture/capture_models.dart';
import '../viewmodels/inspection_capture_viewmodel.dart';
import '../widgets/capture_element_sheet.dart';
import '../widgets/capture_signatory_sheet.dart';
import 'signature_screen.dart';

/// Saisie sur l'appareil : pièces et éléments, signatures, puis génération
/// du PDF qui sera enregistré comme document de l'état des lieux.
class const InspectionCaptureScreen({
  super.key,
  required final CaptureHeader header,
}) extends StatefulWidget {
  @override
  State<InspectionCaptureScreen> createState() =>
      _InspectionCaptureScreenState();
}

class _InspectionCaptureScreenState() extends State<InspectionCaptureScreen> {
  late final _note = TextEditingController(
    text: context.read<InspectionCaptureViewModel>().note,
  );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _edit(
    InspectionCaptureViewModel viewModel,
    CaptureElement element, {
    required bool isNew,
  }) async {
    final photoPicker = context.read<PhotoPicker>();
    final saved = await showAppSheet<CaptureElementEdit>(
      context,
      builder: (_) => CaptureElementSheet(
        element: element,
        photoPicker: photoPicker,
        photoRoom: viewModel.photoRoom,
        isNew: isNew,
      ),
    );
    if (saved == null) return;
    if (saved.remove) {
      viewModel.removeElement(saved.element.id);
    } else {
      viewModel.saveElement(saved.element);
    }
  }

  Future<void> _sign(InspectionCaptureViewModel viewModel, int index) async {
    final result = await Navigator.of(context).push<CaptureSignature>(
      MaterialPageRoute(
        builder: (_) => SignatureScreen(signature: viewModel.signatures[index]),
      ),
    );
    if (result != null) viewModel.setSignature(index, result);
  }

  Future<void> _addSignatory(InspectionCaptureViewModel viewModel) async {
    final added = await showAppSheet<({String name, String capacity})>(
      context,
      builder: (_) => const CaptureSignatorySheet(),
    );
    if (added != null) {
      viewModel.addSignatory(name: added.name, capacity: added.capacity);
    }
  }

  Future<void> _generate(InspectionCaptureViewModel viewModel) async {
    viewModel.setNote(_note.text);
    final result = await viewModel.generate(widget.header);
    if (result != null && mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionCaptureViewModel>();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return SubPageScaffold(
      title: 'Saisie sur l’appareil',
      fallbackRoute: RouteName.agencyInspectionNew,
      footer: AppButton(
        label: 'Générer le PDF',
        expanded: true,
        loading: viewModel.generating,
        onPressed: viewModel.canGenerate && viewModel.everyoneDecided
            ? () => _generate(viewModel)
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          Text(
            [
              '${viewModel.elements.length} élément(s)',
              '${viewModel.photoCount} photo(s)',
              '${viewModel.defectCount} défaut(s)',
              if (viewModel.photoBytes > 0)
                Formatters.fileSize(viewModel.photoBytes),
            ].join(' · '),
            style: muted,
          ),
          const SizedBox(height: AppSpacing.md),
          if (viewModel.error case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          const SectionLabel(title: 'Pièces et éléments'),
          if (viewModel.elements.isEmpty)
            InfoCard(
              child: Text(
                'Ajoutez les éléments relevés pièce par pièce, avec leur état et des photos.',
                style: theme.textTheme.bodyMedium,
              ),
            )
          else
            for (final area in viewModel.areas) ...[
              SectionLabel(title: area),
              RuledGroup(
                children: [
                  for (final element in viewModel.elements.where(
                    (e) => e.area == area,
                  ))
                    RegisterRow(
                      title: element.name,
                      subtitle: [
                        if (element.comment.isNotEmpty) element.comment,
                        if (element.photos.isNotEmpty)
                          '${element.photos.length} photo(s)',
                      ].join(' · '),
                      status: StatusPill(
                        label: element.condition.label,
                        tone: element.condition.defect
                            ? PillTone.danger
                            : PillTone.success,
                      ),
                      onTap: () => _edit(viewModel, element, isNew: false),
                    ),
                ],
              ),
            ],
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _edit(
                viewModel,
                CaptureElement(
                  id: viewModel.nextId(),
                  area: viewModel.elements.lastOrNull?.area ?? '',
                  name: '',
                  condition: ElementCondition.good,
                ),
                isNew: true,
              ),
              child: const Text('Ajouter un élément'),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppTextField(
            label: 'Observations générales',
            placeholder: 'Ex. : logement rendu propre, clés remises',
            controller: _note,
            maxLines: 3,
            maxLength: 1000,
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel(title: 'Signatures'),
          if (viewModel.signatures.isEmpty)
            InfoCard(
              child: Text(
                'Aucun signataire : l’état des lieux sera enregistré non signé.',
                style: theme.textTheme.bodyMedium,
              ),
            )
          else
            RuledGroup(
              children: [
                for (var i = 0; i < viewModel.signatures.length; i++)
                  RegisterRow(
                    title: viewModel.signatures[i].name.isEmpty
                        ? 'Nom à saisir'
                        : viewModel.signatures[i].name,
                    subtitle: viewModel.signatures[i].capacity,
                    status: StatusPill(
                      label: switch (viewModel.signatures[i]) {
                        CaptureSignature(signed: true) => 'Signé',
                        CaptureSignature(refused: true) => 'A refusé de signer',
                        _ => 'À signer',
                      },
                      tone: switch (viewModel.signatures[i]) {
                        CaptureSignature(signed: true) => PillTone.success,
                        CaptureSignature(refused: true) => PillTone.danger,
                        _ => PillTone.warning,
                      },
                    ),
                    onTap: () => _sign(viewModel, i),
                  ),
              ],
            ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _addSignatory(viewModel),
              child: const Text('Ajouter un signataire'),
            ),
          ),
          if (!viewModel.everyoneDecided)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                'Chaque signataire doit signer ou refuser de signer avant la génération du PDF.',
                style: muted,
              ),
            ),
        ],
      ),
    );
  }
}
