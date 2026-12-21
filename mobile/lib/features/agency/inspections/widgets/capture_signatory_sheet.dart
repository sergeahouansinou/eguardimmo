import 'package:flutter/material.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import 'inspection_meta_fields.dart';

class const CaptureSignatorySheet({super.key}) extends StatefulWidget {
  @override
  State<CaptureSignatorySheet> createState() => _CaptureSignatorySheetState();
}

class _CaptureSignatorySheetState() extends State<CaptureSignatorySheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _capacity = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _capacity.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context)
          .pop((name: _name.text.trim(), capacity: _capacity.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: FormSheet(
      title: 'Ajouter un signataire',
      submitLabel: 'Ajouter',
      onSubmit: _submit,
      children: [
        AppTextField(
          label: 'Nom',
          placeholder: 'Ex. : Marie Dupont',
          controller: _name,
          validator: InspectionMetaFields.name,
          maxLength: 120,
        ),
        AppTextField(
          label: 'Qualité',
          placeholder: 'Ex. : Locataire',
          controller: _capacity,
          validator: InspectionMetaFields.capacity,
          maxLength: 60,
        ),
      ],
    ),
  );
}
