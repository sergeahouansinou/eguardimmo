import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/deposit_models.dart';
import '../models/document_kinds.dart';
import '../models/subject_option.dart';
import '../services/document_file_picker.dart';
import '../services/subject_search_service.dart';
import '../viewmodels/deposit_viewmodel.dart';
import '../viewmodels/library_viewmodel.dart';
import '../widgets/deposit_form_sections.dart';
import '../widgets/subject_picker_sheet.dart';
import '../widgets/upload_file_section.dart';

class const DocumentUploadScreen({super.key}) extends StatefulWidget {
  @override
  State<DocumentUploadScreen> createState() => _DocumentUploadScreenState();
}

class _DocumentUploadScreenState() extends State<DocumentUploadScreen> {
  static const cameraError =
      'Impossible d’ouvrir l’appareil photo ou la photothèque. Vérifiez les autorisations de l’application dans les réglages.';

  final _name = TextEditingController();
  final _description = TextEditingController();
  final _logger = const AppLogger();

  @override
  void initState() {
    super.initState();
    final viewModel = context.read<DepositViewModel>();
    _name.addListener(() => viewModel.clearError('display_name'));
    _description.addListener(() => viewModel.clearError('description'));
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _suggestName(DepositViewModel viewModel) {
    final file = viewModel.file;
    if (file == null || _name.text.isNotEmpty) return;
    final dot = file.name.lastIndexOf('.');
    _name.text = dot > 0 ? file.name.substring(0, dot) : file.name;
  }

  Future<void> _pickPhoto(
    DepositViewModel viewModel,
    PhotoSource source,
  ) async {
    final picker = context.read<PhotoPicker>();
    try {
      final photo = await picker.pick(source);
      if (photo == null) return;
      viewModel.attach(PickedDocument(bytes: photo.bytes, name: photo.name));
      _suggestName(viewModel);
    } on Exception catch (error, stack) {
      _logger.error('Photo impossible', error: error, stack: stack);
      viewModel.rejectFile(cameraError);
    }
  }

  Future<void> _pickFile(DepositViewModel viewModel) async {
    final picker = context.read<DocumentFilePicker>();
    try {
      final picked = await picker.pickDocument();
      if (picked == null) return;
      viewModel.attach(picked);
      _suggestName(viewModel);
    } on FileRejectedException catch (error) {
      viewModel.rejectFile(error.message);
    } on Exception catch (error, stack) {
      _logger.error('Fichier illisible', error: error, stack: stack);
      viewModel.rejectFile(
        'Ce fichier ne peut pas être lu. Choisissez-en un autre.',
      );
    }
  }

  Future<void> _pickSubject(
    DepositViewModel viewModel,
    SubjectType? type,
  ) async {
    if (type == null) return;
    if (type == SubjectType.organization) {
      viewModel.setSubject(
        SubjectOption(
          type: type,
          id: viewModel.organization,
          label: 'Toute l’agence',
        ),
      );
      return;
    }
    final picked = await showSubjectPicker(
      context,
      service: context.read<SubjectSearchService>(),
      organization: viewModel.organization,
      types: [type],
    );
    if (picked != null) viewModel.setSubject(picked);
  }

  Future<void> _pickRetention(DepositViewModel viewModel) async {
    final today = context.read<AppClock>().now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final picked = await showWheelDate(
      context: context,
      initialDate:
          viewModel.retentionUntil ??
          DateTime(today.year + 1, today.month, today.day),
      firstDate: tomorrow,
      lastDate: DateTime(today.year + 50),
    );
    if (picked != null) viewModel.setRetention(picked);
  }

  Future<void> _submit(DepositViewModel viewModel) async {
    final created = await viewModel.submit(
      name: _name.text,
      description: _description.text,
      today: context.read<AppClock>().now(),
    );
    if (created == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created.file.scanStatus.readable ? 'Document déposé' : 'Document déposé : consultable dès la fin de l’analyse antivirus',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DepositViewModel>();
    final access = context.watch<DocumentsAccessViewModel>().state.dataOrNull;
    final readOnly = access != null && !access.write;
    return SubPageScaffold(
      title: 'Déposer une pièce',
      fallbackRoute: RouteName.agencyDocumentsHome,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          if (viewModel.formError case final message?)
            InlineMessage(message: message),
          AppButton(
            label: 'Envoyer',
            expanded: true,
            loading: viewModel.busy,
            onPressed: readOnly ? null : () => _submit(viewModel),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          if (readOnly) ...[
            const InlineMessage(
              message: 'Lecture seule : votre rôle ne permet pas de déposer des documents.',
              tone: PillTone.info,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          UploadFileSection(
            file: viewModel.file,
            error: viewModel.fileError ?? viewModel.fieldError(const ['file']),
            busy: viewModel.busy,
            onCamera: () => _pickPhoto(viewModel, PhotoSource.camera),
            onGallery: () => _pickPhoto(viewModel, PhotoSource.gallery),
            onFile: () => _pickFile(viewModel),
          ),
          const SizedBox(height: AppSpacing.xl),
          KindSection(
            selected: viewModel.kind,
            error: viewModel.fieldError(const ['kind']),
            onSelected: viewModel.setKind,
          ),
          const SizedBox(height: AppSpacing.xl),
          SubjectSection(
            kind: viewModel.kind,
            subject: viewModel.subject,
            error: viewModel.fieldError(const ['subject_type', 'subject_id']),
            onPickType: (type) => _pickSubject(viewModel, type),
            onClear: () => viewModel.setSubject(null),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppTextField(
            label: 'Nom du document (facultatif)',
            placeholder: 'Ex. : Diagnostic électricité 2026',
            controller: _name,
            maxLength: DepositViewModel.nameMax,
            textInputAction: TextInputAction.next,
          ),
          FieldError(message: viewModel.fieldError(const ['display_name'])),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Description (facultatif)',
            placeholder: 'Ex. : valable pour tous les lots du bâtiment B',
            controller: _description,
            maxLines: 3,
            maxLength: DepositViewModel.descriptionMax,
          ),
          FieldError(message: viewModel.fieldError(const ['description'])),
          const SizedBox(height: AppSpacing.xl),
          RetentionSection(
            until: viewModel.retentionUntil,
            error: viewModel.fieldError(const ['retention_until']),
            onPick: () => _pickRetention(viewModel),
            onClear: () => viewModel.setRetention(null),
          ),
        ],
      ),
    );
  }
}
