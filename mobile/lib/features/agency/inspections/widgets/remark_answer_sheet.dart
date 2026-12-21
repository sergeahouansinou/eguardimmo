import 'package:flutter/material.dart';

import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_remark.dart';

class const RemarkAnswerSheet({
  super.key,
  required final InspectionRemark remark,
}) extends StatefulWidget {
  static const minLength = 2;
  static const maxLength = 1000;

  @override
  State<RemarkAnswerSheet> createState() => _RemarkAnswerSheetState();
}

class _RemarkAnswerSheetState() extends State<RemarkAnswerSheet> {
  final _body = TextEditingController();
  RemarkAnswer _answer = RemarkAnswer.noted;
  String? _error;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _body.text.trim();
    if (text.length < RemarkAnswerSheet.minLength) {
      setState(() => _error = 'Rédigez une réponse (2 caractères au moins).');
      return;
    }
    Navigator.of(context).pop(RemarkAnswerCommand(answer: _answer, body: text));
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Répondre à la remarque',
    error: _error,
    onSubmit: _submit,
    children: [
      Text(
        '« ${widget.remark.body} »',
        style: Theme.of(context).textTheme.bodyMedium,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
      ChoiceWrap(
        children: [
          for (final answer in RemarkAnswer.values)
            AppChoiceChip(
              label: answer.verb,
              selected: answer == _answer,
              onSelected: () => setState(() => _answer = answer),
            ),
        ],
      ),
      AppTextField(
        label: 'Réponse pour le locataire',
        placeholder: 'Ex. : la fissure sera ajoutée au dossier',
        controller: _body,
        maxLines: 4,
        maxLength: RemarkAnswerSheet.maxLength,
      ),
    ],
  );
}
