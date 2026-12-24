import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../kit/kit_fields.dart';
import '../models/mandate_commands.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import 'file_choice.dart';
import 'sheet_parts.dart';

/// « Activer le mandat » : date de signature et mandat signé (facultatif).
class const ActivateSheet({
  super.key,
  required final MandateFilesViewModel files,
  required final Future<WriteResult> Function(ActivateCommand command) onSubmit,
}) extends StatefulWidget {
  @override
  State<ActivateSheet> createState() => _ActivateSheetState();
}

class _ActivateSheetState() extends State<ActivateSheet> {
  DateTime? _signedOn;
  ChosenFile? _file;
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    final signedOn = _signedOn;
    if (signedOn == null) {
      setState(() => _error = 'Indiquez la date de signature.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onSubmit(
      ActivateCommand(signedOn: signedOn, signedFileId: _file?.id),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
      case WriteIgnored():
        setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MandateSheet(
    title: 'Activer le mandat',
    confirmLabel: 'Activer le mandat',
    busy: _busy,
    onConfirm: _submit,
    children: [
      KitFieldGroup(
        children: [
          KitFieldRow(
            label: 'Signé le',
            required: true,
            child: MandateDateField(
              value: _signedOn,
              label: 'Date de signature',
              invalid: _error != null && _signedOn == null,
              first: DateTime(2000),
              last: DateTime.now(),
              onChanged: (date) => setState(() => _signedOn = date),
            ),
          ),
          KitFieldRow(
            label: 'Mandat signé',
            child: FileChoiceField(
              chosen: _file,
              placeholder: 'Joindre le fichier (facultatif)',
              label: 'Mandat signé',
              onTap: () async {
                final chosen = await showFileChoice(
                  context,
                  files: widget.files,
                );
                if (chosen != null) setState(() => _file = chosen);
              },
            ),
          ),
          if (_error case final message?) SheetError(message: message),
        ],
      ),
    ],
  );
}
