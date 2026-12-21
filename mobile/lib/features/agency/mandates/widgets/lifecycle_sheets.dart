import 'package:flutter/material.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../models/mandate.dart';
import '../models/mandate_commands.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import 'file_chooser.dart';
import 'form_fields.dart';

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

class const ActivateSheet({
  super.key,
  required final MandateFilesViewModel files,
}) extends StatefulWidget {
  @override
  State<ActivateSheet> createState() => _ActivateSheetState();
}

class _ActivateSheetState() extends State<ActivateSheet> {
  DateTime? _signedOn;
  ChosenFile? _file;
  String? _error;

  void _submit() {
    final signedOn = _signedOn;
    if (signedOn == null) {
      setState(() => _error = 'Indiquez la date de signature.');
      return;
    }
    Navigator.of(context)
        .pop(ActivateCommand(signedOn: signedOn, signedFileId: _file?.id));
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Activer le mandat',
    error: _error,
    onSubmit: _submit,
    children: [
      DateField(
        label: 'Date de signature',
        value: _signedOn,
        firstDate: DateTime(2000),
        lastDate: _today(),
        onChanged: (date) => setState(() => _signedOn = date),
      ),
      FileChooser(
        title: 'Mandat signé (facultatif)',
        files: widget.files,
        chosen: _file,
        onChanged: (file) => setState(() => _file = file),
      ),
    ],
  );
}

class const RenewSheet({super.key, required final int suggestedMonths})
    extends StatefulWidget {
  @override
  State<RenewSheet> createState() => _RenewSheetState();
}

class _RenewSheetState() extends State<RenewSheet> {
  late final _months = TextEditingController(text: '${widget.suggestedMonths}');
  String? _error;

  @override
  void dispose() {
    _months.dispose();
    super.dispose();
  }

  void _submit() {
    final months = int.tryParse(_months.text.trim());
    if (months == null || months < 1 || months > 120) {
      setState(() => _error = 'Indiquez une durée de 1 à 120 mois.');
      return;
    }
    Navigator.of(context).pop(months);
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Renouveler le mandat',
    error: _error,
    onSubmit: _submit,
    children: [
      AppTextField(
        label: 'Durée de la prolongation (mois)',
        placeholder: '12',
        controller: _months,
        keyboardType: TextInputType.number,
      ),
    ],
  );
}

class const TerminateSheet({super.key}) extends StatefulWidget {
  @override
  State<TerminateSheet> createState() => _TerminateSheetState();
}

class _TerminateSheetState() extends State<TerminateSheet> {
  final _reason = TextEditingController();
  final _note = TextEditingController();
  DateTime? _notice;
  DateTime? _effective;
  bool _amicable = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason.text.trim();
    final notice = _notice;
    final effective = _effective;
    if (notice == null || effective == null) {
      setState(() => _error = 'Indiquez la date du préavis et celle de fin.');
    } else if (effective.isBefore(notice)) {
      setState(() => _error = 'La fin ne peut pas précéder le préavis.');
    } else if (reason.length < 2) {
      setState(() => _error = 'Indiquez le motif (2 caractères au moins).');
    } else {
      Navigator.of(context).pop(
        TerminateCommand(
          noticeGivenOn: notice,
          effectiveOn: effective,
          reason: reason,
          amicable: _amicable,
          note: _note.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Mettre fin au mandat',
    error: _error,
    submitLabel: 'Voir l’aperçu de la clôture',
    onSubmit: _submit,
    children: [
      DateField(
        label: 'Préavis donné le',
        value: _notice,
        firstDate: DateTime(2000),
        lastDate: _today(),
        onChanged: (date) => setState(() => _notice = date),
      ),
      DateField(
        label: 'Fin effective le',
        value: _effective,
        firstDate: _notice ?? DateTime(2000),
        lastDate: DateTime(2200, 12, 31),
        initialDate: _notice,
        onChanged: (date) => setState(() => _effective = date),
      ),
      AppTextField(
        label: 'Motif',
        placeholder: 'Ex. : vente du bien',
        controller: _reason,
        maxLength: 255,
      ),
      ChoiceField<bool>(
        label: 'Nature de la fin',
        values: const [false, true],
        selected: _amicable,
        labelOf: (amicable) => amicable ? 'À l’amiable' : 'Résiliation',
        onChanged: (amicable) => setState(() => _amicable = amicable),
      ),
      AppTextField(
        label: 'Note interne (facultatif)',
        placeholder: 'Précisions',
        controller: _note,
        maxLines: 2,
        maxLength: 2000,
      ),
    ],
  );
}

class const EndUnitSheet({
  super.key,
  required final MandateUnitLine line,
  required final DateTime mandateEnd,
}) extends StatefulWidget {
  @override
  State<EndUnitSheet> createState() => _EndUnitSheetState();
}

class _EndUnitSheetState() extends State<EndUnitSheet> {
  DateTime? _date;
  String? _error;

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Fin de couverture',
    error: _error,
    onSubmit: () {
      final date = _date;
      if (date == null) {
        setState(() => _error = 'Indiquez la dernière date couverte.');
        return;
      }
      Navigator.of(context).pop(date);
    },
    children: [
      DateField(
        label: 'Dernier jour couvert pour ${widget.line.label}',
        value: _date,
        firstDate: widget.line.validFrom,
        lastDate: widget.mandateEnd,
        onChanged: (date) => setState(() => _date = date),
      ),
    ],
  );
}

class const DismissSheet({super.key}) extends StatefulWidget {
  @override
  State<DismissSheet> createState() => _DismissSheetState();
}

class _DismissSheetState() extends State<DismissSheet> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Écarter la demande de fin',
    onSubmit: () => Navigator.of(context).pop(_note.text.trim()),
    children: [
      AppTextField(
        label: 'Réponse au propriétaire (facultatif)',
        placeholder: 'Ex. : le préavis court jusqu’au 30 juin',
        controller: _note,
        maxLines: 3,
        maxLength: 500,
      ),
    ],
  );
}
