import 'package:flutter/material.dart';

import '../../../../core/widgets/form_sheet.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_enums.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import 'file_chooser.dart';
import 'form_fields.dart';

class const ShareSheet({super.key, required final MandateFilesViewModel files})
    extends StatefulWidget {
  @override
  State<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState() extends State<ShareSheet> {
  MandateDocumentKind _kind = MandateDocumentKind.mandate;
  ChosenFile? _file;
  String? _error;

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Partager avec le mandant',
    error: _error,
    onSubmit: () {
      final file = _file;
      if (file == null) {
        setState(() => _error = 'Choisissez ou déposez une pièce.');
        return;
      }
      Navigator.of(context)
          .pop(ShareCommand(storedFileId: file.id, kind: _kind));
    },
    children: [
      ChoiceField<MandateDocumentKind>(
        label: 'Nature de la pièce',
        values: MandateDocumentKind.shareableKinds,
        selected: _kind,
        labelOf: (kind) => kind.label,
        onChanged: (kind) => setState(() => _kind = kind),
      ),
      FileChooser(
        title: 'Pièce à partager',
        files: widget.files,
        chosen: _file,
        onChanged: (file) => setState(() => _file = file),
      ),
    ],
  );
}
