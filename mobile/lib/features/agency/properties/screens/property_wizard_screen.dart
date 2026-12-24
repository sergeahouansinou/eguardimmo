import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_logger.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/load_state.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_sheets.dart';
import '../models/property_wizard_args.dart';
import '../models/wizard_form.dart';
import '../models/wizard_validation.dart';
import '../viewmodels/property_wizard_viewmodel.dart';
import '../widgets/lot_icons.dart';
import '../widgets/lot_toast.dart';
import '../widgets/wizard_details_step.dart';
import '../widgets/wizard_extras_step.dart';
import '../widgets/wizard_gallery_step.dart';
import '../widgets/wizard_price_step.dart';
import '../widgets/wizard_progress.dart';
import '../widgets/wizard_rooms_step.dart';
import '../widgets/wizard_stepper.dart';

class const PropertyWizardScreen({
  super.key,
  final AppLogger logger = const AppLogger(),
}) extends StatefulWidget {
  @override
  State<PropertyWizardScreen> createState() => _PropertyWizardScreenState();
}

class _PropertyWizardScreenState() extends State<PropertyWizardScreen> {
  int _index = 0;
  final Set<WizardStep> _attempted = {};

  PropertyWizardViewModel get _wizard =>
      context.read<PropertyWizardViewModel>();

  void _go(int index) => setState(() => _index = index);

  void _next() {
    final wizard = _wizard;
    final step = wizard.form.steps[_index];
    if (wizard.check(step).isNotEmpty) {
      setState(() => _attempted.add(step));
      return;
    }
    _go(_index + 1);
  }

  Future<void> _submit() async {
    final wizard = _wizard;
    final steps = wizard.form.steps;
    final invalid = WizardValidation.firstInvalid(
      wizard.form,
      currency: wizard.currency,
    );
    if (invalid != null) {
      setState(() {
        _attempted.addAll(steps);
        _index = steps.indexOf(invalid);
      });
      return;
    }
    final ok = await wizard.submit();
    if (!mounted) return;
    if (ok) {
      showLotToast(
        context,
        wizard.isEdit
            ? 'Annonce modifiée avec succès'
            : 'Annonce créée avec succès',
      );
      Navigator.of(context).pop(
        PropertyWizardResult(
          propertyId: wizard.propertyId!,
          unitId: wizard.unitId,
        ),
      );
      return;
    }
    final target = _stepOfFirstServerError(wizard);
    if (target != null) setState(() => _index = steps.indexOf(target));
  }

  WizardStep? _stepOfFirstServerError(PropertyWizardViewModel wizard) {
    for (final key in wizard.fieldErrors.keys) {
      final step = WizardValidation.stepOfKey[key];
      if (step != null && wizard.form.steps.contains(step)) return step;
    }
    return null;
  }

  Future<void> _choosePhoto() async {
    final wizard = _wizard;
    final source = await showAgSheet<PhotoSource>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AgSheetHeader(title: 'Ajouter des photos'),
          AgSheetGroup(
            children: [
              AgSheetRow(
                label: 'Prendre une photo',
                icon: LotIcons.camera,
                onTap: () => Navigator.of(sheet).pop(PhotoSource.camera),
              ),
              AgSheetRow(
                label: 'Choisir dans la galerie',
                icon: LotIcons.photos,
                onTap: () => Navigator.of(sheet).pop(PhotoSource.gallery),
              ),
            ],
          ),
        ],
      ),
    );
    if (source == null || !mounted) return;
    final PickedPhoto? photo;
    try {
      photo = await context.read<PhotoPicker>().pick(source);
    } on PlatformException catch (failure, stack) {
      widget.logger.error(
        'Sélection de photo impossible',
        error: failure,
        stack: stack,
      );
      if (!mounted) return;
      showLotToast(
        context,
        failure.code.contains('access_denied')
            ? 'L’accès aux photos est refusé. Autorisez-le dans les réglages du téléphone.'
            : source == PhotoSource.camera
            ? 'L’appareil photo n’est pas disponible.'
            : AsyncViewModel.genericFailure,
        error: true,
      );
      return;
    }
    if (photo == null) return;
    final problem = wizard.addPhoto(photo.bytes, photo.name);
    if (problem != null && mounted) showLotToast(context, problem, error: true);
  }

  Future<void> _remove(WizardPhoto photo) async {
    final wizard = _wizard;
    final problem = await wizard.removePhoto(photo);
    if (!mounted) return;
    if (problem != null) {
      showLotToast(context, problem, error: true);
    } else if (photo.uploadedId != null) {
      showLotToast(context, 'Image supprimée avec succès');
    }
  }

  @override
  Widget build(BuildContext context) {
    final wizard = context.watch<PropertyWizardViewModel>();
    return switch (wizard.state) {
      Idle() || Loading(previous: null) => const AgSubPage(
        title: 'Annonce',
        body: Center(child: CircularProgressIndicator()),
      ),
      Failed(:final message, previous: null) => AgSubPage(
        title: 'Annonce',
        body: Center(
          child: AgEmpty(
            title: 'Chargement impossible',
            message: message,
            icon: LotIcons.alert,
          ),
        ),
        dock: AgDock(
          children: [AgDockButton(label: 'Réessayer', onPressed: wizard.load)],
        ),
      ),
      _ => _content(wizard),
    };
  }

  Widget _content(PropertyWizardViewModel wizard) {
    final form = wizard.form;
    final steps = form.steps;
    final index = _index.clamp(0, steps.length - 1);
    final step = steps[index];
    final last = index == steps.length - 1;
    final errors = {
      if (_attempted.contains(step)) ...wizard.check(step),
      ...wizard.fieldErrors,
    };
    final failure = wizard.failure;
    return AgSubPage(
      title: wizard.isEdit ? 'Édition' : form.kind.label,
      dock: AgDock(
        children: [
          if (index > 0)
            AgDockSide(
              label: 'Précédent',
              onPressed: wizard.busy ? null : () => _go(index - 1),
            ),
          AgDockButton(
            label: !last
                ? 'Suivant'
                : failure != null
                ? 'Réessayer'
                : wizard.isEdit
                ? 'Sauvegarder'
                : 'Ajouter',
            busy: wizard.busy,
            onPressed: wizard.busy ? null : (last ? _submit : _next),
          ),
        ],
      ),
      body: AgSubPage.list(
        withDock: true,
        children: [
          if (steps.length > 1)
            WizardStepper(
              steps: steps,
              current: index,
              onSelected: wizard.busy ? (_) {} : _go,
            ),
          if (failure != null)
            WizardProgress(
              stages: [
                WizardStage.site,
                if (form.kind.hasUnit) ...[
                  WizardStage.lot,
                  WizardStage.listing,
                ],
                if (form.photos.isNotEmpty) WizardStage.photos,
              ],
              completed: wizard.completed,
              failure: failure,
            ),
          switch (step) {
            WizardStep.details => WizardDetailsStep(
              wizard: wizard,
              errors: errors,
            ),
            WizardStep.price => WizardPriceStep(wizard: wizard, errors: errors),
            WizardStep.rooms => WizardRoomsStep(wizard: wizard, errors: errors),
            WizardStep.extras => WizardExtrasStep(
              wizard: wizard,
              errors: errors,
            ),
            WizardStep.gallery => WizardGalleryStep(
              photos: form.photos,
              error: errors[WizardValidation.photosKey],
              onAdd: _choosePhoto,
              onRemove: _remove,
            ),
          },
        ],
      ),
    );
  }
}
