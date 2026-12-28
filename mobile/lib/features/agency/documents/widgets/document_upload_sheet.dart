import 'package:flutter/material.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../forms/select_field.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_dashed_button.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_pill_button.dart';
import '../../org_ui/ag_style.dart';
import '../models/document_kinds.dart';
import '../models/document_presentation.dart';
import '../models/library_document.dart';
import '../services/document_file_picker.dart';
import '../services/subject_search_service.dart';
import '../viewmodels/deposit_viewmodel.dart';
import 'subject_picker_sheet.dart';

/// Feuille « Ajouter un document ». Elle se pose au-dessus de la route : tout
/// ce dont elle a besoin lui est passé explicitement. Renvoie le document créé.
Future<LibraryDocument?> showDocumentUpload(
  BuildContext context, {
  required DepositViewModel deposit,
  required DocumentFilePicker picker,
  required SubjectSearchService subjects,
  required AppClock clock,
}) => showAgSheet<LibraryDocument>(
  context,
  builder: (_) => _UploadSheet(
    deposit: deposit,
    picker: picker,
    subjects: subjects,
    clock: clock,
  ),
);

class const _UploadSheet({
  required final DepositViewModel deposit,
  required final DocumentFilePicker picker,
  required final SubjectSearchService subjects,
  required final AppClock clock,
}) extends StatefulWidget {
  @override
  State<_UploadSheet> createState() => _UploadSheetState();
}

class _UploadSheetState() extends State<_UploadSheet> {
  final _name = TextEditingController();
  String? _error;
  bool _retentionBad = false;

  DepositViewModel get _deposit => widget.deposit;

  @override
  void initState() {
    super.initState();
    _deposit.addListener(_refresh);
  }

  @override
  void dispose() {
    _deposit.removeListener(_refresh);
    _deposit.dispose();
    _name.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _pickFile() async {
    try {
      final picked = await widget.picker.pickDocument();
      if (picked == null) return;
      _deposit.attach(picked);
      setState(() => _error = _deposit.fileError);
    } on FileRejectedException catch (error) {
      _deposit.rejectFile(error.message);
      setState(() => _error = error.message);
    } on Exception catch (error, stack) {
      const AppLogger().error('Fichier illisible', error: error, stack: stack);
      const message = 'Ce fichier ne peut pas être lu. Choisissez-en un autre.';
      _deposit.rejectFile(message);
      setState(() => _error = message);
    }
  }

  Future<void> _pickRetention() async {
    final today = widget.clock.now();
    final picked = await showWheelDate(
      context: context,
      initialDate:
          _deposit.retentionUntil ??
          DateTime(today.year + 1, today.month, today.day),
      firstDate: DateTime(today.year, today.month, today.day + 1),
      lastDate: DateTime(today.year + 50),
    );
    if (picked == null) return;
    _deposit.setRetention(picked);
    setState(() {
      _retentionBad = false;
      _error = null;
    });
  }

  Future<void> _pickSubject(SubjectType type) async {
    final picked = await showSubjectPicker(
      context,
      service: widget.subjects,
      organization: _deposit.organization,
      types: [type],
    );
    if (picked != null) _deposit.setSubject(picked);
  }

  Future<void> _submit() async {
    final today = widget.clock.now();
    final until = _deposit.retentionUntil;
    if (_deposit.file == null) {
      setState(() => _error = 'Sélectionnez un fichier.');
      return;
    }
    if (until != null &&
        !DateUtils.dateOnly(until).isAfter(DateUtils.dateOnly(today))) {
      setState(() {
        _retentionBad = true;
        _error = 'La date de conservation doit être postérieure à aujourd’hui.';
      });
      return;
    }
    final created = await _deposit.submit(
      name: _name.text,
      description: '',
      today: today,
    );
    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(created);
      return;
    }
    setState(() => _error = _deposit.formError);
  }

  Future<void> _pickKind() async {
    final picked = await showSelectSheet<LibraryKind>(
      context,
      title: 'Catégorie',
      options: [
        for (final kind in libraryCategories)
          SelectOption(value: kind, label: categoryLabel(kind)),
      ],
      selected: _deposit.kind,
    );
    if (picked != null && mounted) _deposit.setKind(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final file = _deposit.file;
    final required = _deposit.requiredSubject;
    final until = _deposit.retentionUntil;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AgSheetTitle(title: 'Ajouter un document'),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                AgFieldSet(
                  children: [
                    AgFieldRow(
                      label: 'Fichier',
                      required: true,
                      stacked: true,
                      child: AgDashedButton(
                        icon: AgFileIcons.file,
                        invalid: _deposit.fileError != null,
                        label: file == null
                            ? 'Choisir un fichier'
                            : '${file.name} · ${Formatters.fileSize(file.bytes.length)}',
                        onPressed: _deposit.busy ? null : _pickFile,
                      ),
                    ),
                    AgFieldRow(
                      label: 'Catégorie',
                      required: true,
                      stacked: true,
                      child: AgPickerField(
                        semanticLabel: 'Catégorie',
                        value: libraryCategories.contains(_deposit.kind)
                            ? categoryLabel(_deposit.kind)
                            : null,
                        placeholder: 'Choisir une catégorie',
                        onTap: _pickKind,
                      ),
                    ),
                    if (required != null)
                      AgFieldRow(
                        label: 'Rattaché à',
                        required: true,
                        child: AgPickerField(
                          semanticLabel: 'Rattaché à',
                          value: _deposit.subject?.label,
                          placeholder: required == SubjectType.lease
                              ? 'Choisir un bail'
                              : 'Choisir un mandat',
                          onTap: () => _pickSubject(required),
                        ),
                      ),
                    AgFieldRow(
                      label: 'Nom affiché',
                      child: AgTextInput(
                        controller: _name,
                        placeholder: 'Ex. Mandat de gestion Les Tilleuls',
                        semanticLabel: 'Nom affiché',
                        maxLength: DepositViewModel.nameMax,
                        capitalization: TextCapitalization.sentences,
                      ),
                    ),
                    AgFieldRow(
                      label: 'Conserver jusqu’au',
                      child: AgPickerField(
                        semanticLabel: 'Conserver jusqu’au',
                        value: until == null
                            ? null
                            : Formatters.dateLong(until),
                        placeholder: 'Ex. 31 déc. 2036',
                        invalid: _retentionBad,
                        icon: AgFileIcons.calendar,
                        onTap: _pickRetention,
                      ),
                    ),
                    if (_error case final message?)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(message, style: AgText.error),
                        ),
                      ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: AgPillButton(
                        label: 'Annuler',
                        onPressed: _deposit.busy
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ),
                    Expanded(
                      child: AgButton(
                        label: 'Ajouter',
                        busy: _deposit.busy,
                        onPressed: _submit,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
