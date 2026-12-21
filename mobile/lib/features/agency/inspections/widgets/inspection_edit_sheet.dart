import 'package:flutter/material.dart';

import '../../../../core/widgets/form_sheet.dart';
import '../models/inspection.dart';
import 'inspection_meta_controller.dart';
import 'inspection_meta_fields.dart';

/// Correction d'un brouillon : métadonnées seulement. Le PDF déjà enregistré
/// ne se remplace pas ; l'API n'en prévoit pas la modification.
class const InspectionEditSheet({
  super.key,
  required final Inspection inspection,
}) extends StatefulWidget {
  @override
  State<InspectionEditSheet> createState() => _InspectionEditSheetState();
}

class _InspectionEditSheetState() extends State<InspectionEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = InspectionMetaController(
    initialKind: widget.inspection.kind,
    initialDate: widget.inspection.performedOn,
    initialPerformer: widget.inspection.performer,
    initialSignatories: widget.inspection.signatories,
    initialExitMatches: widget.inspection.exitMatchesEntry,
    kindLocked: true,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_controller.toMeta());
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: FormSheet(
      title: 'Modifier le brouillon',
      submitLabel: 'Enregistrer',
      onSubmit: _submit,
      children: [
        InspectionMetaFields(controller: _controller, showKind: false),
      ],
    ),
  );
}
