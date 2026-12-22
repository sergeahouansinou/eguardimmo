import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../inspections_route_names.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_detail.dart';
import '../viewmodels/inspection_signature_viewmodel.dart';
import '../widgets/inspection_docks.dart';
import '../widgets/inspection_element_pickers.dart';
import '../widgets/inspection_icons.dart';
import '../widgets/inspection_signature_sheets.dart';
import '../widgets/inspection_signature_steps.dart';
import '../widgets/signature_pad.dart';

/// Planche 110 : clôture de l'état des lieux, signatures et publication.
class const InspectionSignatureScreen({super.key}) extends StatefulWidget {
  @override
  State<InspectionSignatureScreen> createState() =>
      _InspectionSignatureScreenState();
}

class _InspectionSignatureScreenState()
    extends State<InspectionSignatureScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _pad = SignaturePadController();
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    _pad.addListener(_onPad);
  }

  @override
  void dispose() {
    _pad.removeListener(_onPad);
    _pad.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    super.dispose();
  }

  void _onPad() => setState(() {});

  void _prefill(InspectionSignatureViewModel viewModel) {
    if (_prefilled || viewModel.state.dataOrNull == null) return;
    _prefilled = true;
    _firstName.text = viewModel.firstName;
    _lastName.text = viewModel.lastName;
    _email.text = viewModel.email;
  }

  Future<void> _identity(InspectionSignatureViewModel viewModel) async {
    if (viewModel.identity != null) {
      viewModel.setIdentity(null);
      return;
    }
    final source = await pickPhotoSource(context);
    if (source == null || !mounted) return;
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
    viewModel.setIdentity(
      ElementPhotoUpload(bytes: photo.bytes, name: photo.name),
    );
  }

  Future<void> _confirm(InspectionSignatureViewModel viewModel) async {
    final image = await _pad.export();
    if (image == null || !mounted) return;
    if (viewModel.step == SignatureStep.inspector) {
      viewModel.confirmInspector(image);
      _pad.clear();
      return;
    }
    final result = await viewModel.confirmClient(image);
    if (!mounted) return;
    _closed(result, 'État des lieux clôturé avec succès');
  }

  Future<void> _refuse(InspectionSignatureViewModel viewModel) async {
    final reason = await showRefusalSheet(context);
    if (reason == null || !mounted) return;
    final result = await viewModel.refuseClient(reason);
    if (!mounted) return;
    _closed(result, 'Refus de signature enregistré');
  }

  void _closed(WriteResult result, String success) {
    switch (result) {
      case WriteDone():
        showPlancheToast(context, success);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _publish(InspectionSignatureViewModel viewModel) async {
    final result = await viewModel.publish();
    if (!mounted) return;
    _closed(result, 'État des lieux publié : le locataire est notifié');
  }

  Widget? _dock(
    InspectionSignatureViewModel viewModel,
    InspectionDetail detail,
  ) => switch (viewModel.step) {
    SignatureStep.info => PlancheDock(
      primary: PlancheDockButton.primary(
        label: 'Continuer vers les signatures',
        icon: InspectionIcons.arrow,
        onPressed: () {
          if (viewModel.continueToSignatures()) _pad.clear();
        },
      ),
    ),
    SignatureStep.inspector || SignatureStep.client => InspectionStackedDock(
      label: 'Confirmer la signature',
      loading: viewModel.busy,
      onPressed: !_pad.hasDrawn || viewModel.busy
          ? null
          : () => _confirm(viewModel),
      actions: [
        PlancheTextButton(
          label: 'Étape précédente',
          icon: PlancheIcons.back,
          neutral: true,
          onPressed: viewModel.busy
              ? null
              : () {
                  _pad.clear();
                  viewModel.previous();
                },
        ),
        if (viewModel.step == SignatureStep.client)
          PlancheTextButton(
            label: 'Le client refuse de signer',
            icon: InspectionIcons.refuse,
            danger: true,
            onPressed: viewModel.busy ? null : () => _refuse(viewModel),
          ),
      ],
    ),
    SignatureStep.done => PlancheDock(
      primary: PlancheDockButton.primary(
        label: detail.inspection.publishedAt == null
            ? 'Publier au locataire'
            : 'Publié le ${Formatters.dateLong(detail.inspection.publishedAt!)}',
        icon: PlancheIcons.send,
        loading: viewModel.busy,
        onPressed: detail.inspection.isPublished || viewModel.busy
            ? null
            : () => _publish(viewModel),
      ),
      end: [
        PlancheDockButton.text(
          label: 'Voir le rapport',
          icon: PlancheIcons.document,
          onPressed: () => Navigator.pushNamed<Object?>(
            context,
            InspectionRoutes.report,
            arguments: ResourceArgs(detail.inspection.id),
          ),
        ),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionSignatureViewModel>();
    _prefill(viewModel);
    final detail = viewModel.state.dataOrNull;
    final step = viewModel.step;
    final frozen = _pad.isDrawing;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Signature'),
      filters: PlancheSteps(
        count: 3,
        current: (step.index + 1).clamp(1, 3),
        semanticLabel: 'Étape ${(step.index + 1).clamp(1, 3)} sur 3',
      ),
      dock: detail == null ? null : _dock(viewModel, detail),
      body: PlanningBody<InspectionDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, detail) => ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            physics: frozen ? const NeverScrollableScrollPhysics() : null,
          ),
          child: PlancheScroll(
            hasDock: true,
            children: [
              switch (step) {
                SignatureStep.info => SignatureInfoStep(
                  viewModel: viewModel,
                  firstName: _firstName,
                  lastName: _lastName,
                  email: _email,
                  onIdentity: () => _identity(viewModel),
                ),
                SignatureStep.inspector ||
                SignatureStep.client => SignaturePadStep(
                  viewModel: viewModel,
                  detail: detail,
                  controller: _pad,
                  now: context.read<AppClock>().now(),
                ),
                SignatureStep.done => SignatureDoneStep(detail: detail),
              },
            ],
          ),
        ),
      ),
    );
  }
}
