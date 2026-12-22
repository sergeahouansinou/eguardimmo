import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/photo_picker.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection_catalog.dart';
import '../models/inspection_commands.dart';
import '../viewmodels/inspection_element_viewmodel.dart';
import '../widgets/inspection_badges.dart';
import '../widgets/inspection_catalog_dialog.dart';
import '../widgets/inspection_element_pickers.dart';
import '../widgets/inspection_mic_button.dart';
import '../widgets/inspection_photo_strip.dart';
import '../widgets/inspection_textarea.dart';

/// Planche 109 : ajout d'un élément (pièce, type, état, commentaire, relevé
/// de compteur et photos) à un état des lieux en cours.
class const InspectionElementScreen({super.key}) extends StatefulWidget {
  @override
  State<InspectionElementScreen> createState() =>
      _InspectionElementScreenState();
}

class _InspectionElementScreenState() extends State<InspectionElementScreen> {
  final _comment = TextEditingController();
  final _commentFocus = FocusNode();
  final _meter = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    _commentFocus.dispose();
    _meter.dispose();
    super.dispose();
  }

  Future<void> _createEntry(
    InspectionElementViewModel viewModel,
    CatalogKind kind,
  ) async {
    final zone = kind == CatalogKind.zone;
    final input = await showCatalogDialog(
      context,
      title: zone ? 'Nouvelle zone' : 'Nouveau type',
      namePlaceholder: zone
          ? 'Ex : Chambre 4, Terrasse…'
          : 'Ex : Rideau, Ventilateur…',
      confirmLabel: 'Créer',
    );
    if (input == null || !mounted) return;
    final result = await viewModel.createEntry(kind, input.name);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(
          context,
          zone ? 'Zone « ${input.name} » créée' : 'Type « ${input.name} » créé',
        );
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _addPhoto(InspectionElementViewModel viewModel) async {
    final source = await pickPhotoSource(context);
    if (source == null || !mounted) return;
    if (!viewModel.canAddPhoto) {
      showPlancheToast(
        context,
        InspectionElementViewModel.photoLimit,
        error: true,
      );
      return;
    }
    final PickedPhoto? photo;
    try {
      photo = await context.read<PhotoPicker>().pick(source);
    } on PlatformException {
      if (!mounted) return;
      showPlancheToast(
        context,
        source == PhotoSource.camera
            ? 'L’appareil photo n’est pas disponible.'
            : 'L’accès aux photos est refusé. Autorisez-le dans les réglages du téléphone.',
        error: true,
      );
      return;
    }
    if (photo == null) return;
    viewModel.addPhoto(
      ElementPhotoUpload(bytes: photo.bytes, name: photo.name),
    );
  }

  Future<void> _submit(InspectionElementViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, 'Élément ajouté à l’état des lieux');
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored() || null:
        break;
    }
  }

  void _dictate() {
    _commentFocus.requestFocus();
    showPlancheToast(context, dictationHint);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionElementViewModel>();
    final condition = viewModel.condition;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Ajouter un élément'),
      dock: PlancheDock(
        primary: PlancheDockButton.primary(
          label: 'Ajouter l’élément',
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _submit(viewModel),
        ),
      ),
      body: PlanningBody<InspectionCatalogs>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, catalogs) => PlancheScroll(
          hasDock: true,
          children: [
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Zone / Pièce',
                  required: true,
                  error: viewModel.zoneError,
                  child: _PickerRow(
                    plusTooltip: 'Créer une zone',
                    onPlus: () => _createEntry(viewModel, CatalogKind.zone),
                    child: PlancheSelectField(
                      value: viewModel.zone?.name,
                      placeholder: 'Sélectionner une zone',
                      semanticLabel: 'Zone / Pièce',
                      invalid: viewModel.zoneError != null,
                      onTap: () async {
                        final picked = await pickCatalogZone(
                          context,
                          catalogs.zones,
                          viewModel.zone,
                        );
                        if (picked != null) viewModel.selectZone(picked);
                      },
                    ),
                  ),
                ),
                PlancheField(
                  label: 'Type d’élément',
                  required: true,
                  error: viewModel.typeError,
                  child: _PickerRow(
                    plusTooltip: 'Créer un type d’élément',
                    onPlus: () => _createEntry(viewModel, CatalogKind.type),
                    child: PlancheSelectField(
                      value: viewModel.type?.name,
                      placeholder: 'Sélectionner un type',
                      semanticLabel: 'Type d’élément',
                      invalid: viewModel.typeError != null,
                      onTap: () async {
                        final picked = await pickCatalogType(
                          context,
                          catalogs.types,
                          viewModel.type,
                        );
                        if (picked != null) viewModel.selectType(picked);
                      },
                    ),
                  ),
                ),
                PlancheField(
                  label: 'Statut',
                  required: true,
                  error: viewModel.conditionError,
                  child: PlancheSelectField(
                    value: condition?.label,
                    placeholder: 'Sélectionner un statut',
                    semanticLabel: 'Statut',
                    icon: condition?.icon,
                    iconColor: condition?.iconTone.iconColor,
                    invalid: viewModel.conditionError != null,
                    onTap: () async {
                      final picked = await pickCondition(context, condition);
                      if (picked != null) viewModel.selectCondition(picked);
                    },
                  ),
                ),
                PlancheField(
                  label: 'Commentaire',
                  stacked: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Expanded(
                        child: InspectionTextarea(
                          controller: _comment,
                          focusNode: _commentFocus,
                          hint: 'Observations…',
                          semanticLabel: 'Commentaire',
                          maxLength: 1000,
                          onChanged: viewModel.setComment,
                        ),
                      ),
                      InspectionMicButton(
                        tooltip: 'Dicter le commentaire',
                        onPressed: _dictate,
                      ),
                    ],
                  ),
                ),
                PlancheField(
                  label: 'Relevé compteur (optionnel)',
                  error: viewModel.meterError,
                  child: PlancheTextInput(
                    controller: _meter,
                    hint: '0,00',
                    semanticLabel: 'Relevé compteur',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    invalid: viewModel.meterError != null,
                    onChanged: viewModel.setMeter,
                  ),
                ),
              ],
            ),
            PlancheSectionHeader(
              title:
                  'Photos (${viewModel.photos.length}/${ElementDraft.maxPhotos})',
            ),
            InspectionPhotoStrip(
              photos: viewModel.photos,
              onRemove: viewModel.removePhoto,
              onAdd: () => _addPhoto(viewModel),
            ),
          ],
        ),
      ),
    );
  }
}

class const _PickerRow({
  required final Widget child,
  required final String plusTooltip,
  required final VoidCallback onPlus,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: child),
      Tooltip(
        message: plusTooltip,
        child: Semantics(
          button: true,
          label: plusTooltip,
          excludeSemantics: true,
          child: InkWell(
            onTap: onPlus,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: PlancheColors.line)),
              ),
              child: const Icon(
                PlancheIcons.plus,
                size: 20,
                color: PlancheColors.accentDark,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
