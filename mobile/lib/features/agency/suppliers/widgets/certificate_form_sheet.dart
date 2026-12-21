import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/upload_zone.dart';
import '../models/supplier_certificate.dart';
import '../services/document_file_picker.dart';
import '../viewmodels/supplier_documents_viewmodel.dart';
import 'date_field.dart';

/// Ajout d'une pièce, ou renouvellement de [renewing] (type figé). La feuille
/// envoie elle-même la demande pour garder les erreurs du serveur sous les
/// champs concernés.
class const CertificateFormSheet({
  super.key,
  required final SupplierDocumentsViewModel viewModel,
  required final DocumentFilePicker picker,
  final SupplierCertificate? renewing,
}) extends StatefulWidget {
  @override
  State<CertificateFormSheet> createState() => _CertificateFormSheetState();
}

class _CertificateFormSheetState() extends State<CertificateFormSheet> {
  final _reference = TextEditingController();
  late String? _typeId = _defaultType();
  late DateTime _issuedOn = _today();
  DateTime? _expiresOn;
  PickedDocument? _file;
  String? _error;
  Map<String, List<String>> _fields = const {};
  final _local = <String, String>{};

  DateTime _today() {
    final now = context.read<AppClock>().now();
    return DateTime(now.year, now.month, now.day);
  }

  String? _defaultType() {
    final renewing = widget.renewing;
    if (renewing != null) return renewing.typeId;
    final types = widget.viewModel.state.dataOrNull?.types ?? const [];
    for (final type in types) {
      if (type.key == CertificateType.liabilityKey) return type.id;
    }
    return types.firstOrNull?.id;
  }

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  String? _fieldError(String key) => _local[key] ?? _fields[key]?.firstOrNull;

  Future<void> _pick() async {
    try {
      final picked = await widget.picker.pick();
      if (picked != null && mounted) {
        setState(() {
          _file = picked;
          _local.remove('file');
          _fields = {..._fields}..remove('stored_file_id');
        });
      }
    } on DocumentRejected catch (rejected) {
      if (mounted) setState(() => _local['file'] = rejected.message);
    } on Exception catch (error, stack) {
      const AppLogger().error(
        'Choix du fichier impossible',
        error: error,
        stack: stack,
      );
      if (mounted) {
        setState(() => _local['file'] = 'Le fichier n’a pas pu être lu.');
      }
    }
  }

  Future<void> _submit() async {
    final expires = _expiresOn;
    final problems = <String, String>{
      if (_typeId == null) 'type': 'Choisissez le type de document.',
      if (expires != null && expires.isBefore(_issuedOn))
        'expires_on': 'L’échéance ne peut pas précéder la date d’émission.',
      if (_file == null) 'file': 'Choisissez le fichier du document.',
    };
    setState(() {
      _local
        ..clear()
        ..addAll(problems);
      _fields = const {};
      _error = null;
    });
    if (problems.isNotEmpty) return;
    final input = CertificateInput(
      issuedOn: _issuedOn,
      reference: _reference.text.trim(),
      expiresOn: expires,
    );
    final renewing = widget.renewing;
    final result = renewing == null
        ? await widget.viewModel.add(_typeId!, input, _file)
        : await widget.viewModel.renew(renewing, input, _file);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(true);
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _fields = fieldErrors;
          _error = fieldErrors.isEmpty ? message : null;
        });
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = widget.viewModel.state.dataOrNull?.types ?? const [];
    final renewing = widget.renewing;
    final today = _today();
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) => FormSheet(
        title: renewing == null ? 'Ajouter un document' : 'Renouveler la pièce',
        submitLabel: renewing == null
            ? 'Enregistrer le document'
            : 'Enregistrer le renouvellement',
        error: _error,
        onSubmit: _submit,
        children: [
          if (renewing != null)
            Text(
              renewing.typeLabel,
              style: Theme.of(context).textTheme.titleMedium,
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  'Type de document',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                ChoiceWrap(
                  children: [
                    for (final type in types)
                      AppChoiceChip(
                        label: type.label,
                        selected: type.id == _typeId,
                        onSelected: () => setState(() => _typeId = type.id),
                      ),
                  ],
                ),
                if (_fieldError('type') ??
                        _fieldError('certificate_type_term_id')
                    case final message?)
                  Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          AppTextField(
            label: 'Référence (facultatif)',
            placeholder: 'Ex. : numéro de contrat',
            controller: _reference,
            maxLength: 120,
          ),
          DateField(
            label: 'Date d’émission',
            value: _issuedOn,
            firstDate: DateTime(2000),
            lastDate: DateTime(today.year + 1, 12, 31),
            errorText: _fieldError('issued_on'),
            onChanged: (date) => setState(() {
              if (date != null) _issuedOn = date;
            }),
          ),
          DateField(
            label: 'Échéance (facultatif)',
            value: _expiresOn,
            initialDate: _issuedOn,
            firstDate: DateTime(2000),
            lastDate: DateTime(today.year + 30, 12, 31),
            clearable: true,
            errorText: _fieldError('expires_on'),
            onChanged: (date) => setState(() => _expiresOn = date),
          ),
          UploadZone(
            title: _file?.name ?? 'Fichier du document',
            hint: _file == null
                ? 'PDF, JPEG, PNG ou WebP · 10 Mo au plus'
                : Formatters.fileSize(_file!.bytes.length),
            icon: Icons.attach_file_rounded,
            busy: widget.viewModel.busy,
            actions: [
              UploadAction(
                label: _file == null
                    ? 'Choisir un fichier'
                    : 'Changer de fichier',
                icon: Icons.folder_open_outlined,
                onPressed: _pick,
              ),
            ],
            error: _fieldError('file') ?? _fieldError('stored_file_id'),
          ),
        ],
      ),
    );
  }
}
