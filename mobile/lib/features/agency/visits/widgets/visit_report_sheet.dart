import 'package:flutter/material.dart';

import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../models/visit_status.dart';

class const VisitReportInput({
  required final VisitStatus outcome,
  required final String text,
}) {
  static const textMax = 2000;
}

Future<VisitReportInput?> showVisitReportSheet(
  BuildContext context, {
  VisitStatus? outcome,
  String? text,
}) => showAppSheet<VisitReportInput>(
  context,
  builder: (_) => _VisitReportSheet(outcome: outcome, text: text),
);

class const _VisitReportSheet({final VisitStatus? outcome, final String? text})
    extends StatefulWidget {
  @override
  State<_VisitReportSheet> createState() => _VisitReportSheetState();
}

class _VisitReportSheetState() extends State<_VisitReportSheet> {
  late VisitStatus _outcome = widget.outcome ?? VisitStatus.done;
  late final TextEditingController _text = TextEditingController(
    text: widget.text,
  );
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _text.text.trim();
    if (text.length > VisitReportInput.textMax) {
      setState(() => _error = '2 000 caractères au plus.');
    } else if (text.contains('<') || text.contains('>')) {
      setState(() => _error = 'Les signes < et > ne sont pas acceptés.');
    } else {
      Navigator.of(context)
          .pop(VisitReportInput(outcome: _outcome, text: text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: 'Compte rendu de visite',
      submitLabel: 'Enregistrer',
      onSubmit: _submit,
      children: [
        Text(
          'Issue de la visite',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        ChoiceWrap(
          children: [
            for (final outcome in const [VisitStatus.done, VisitStatus.noShow])
              AppChoiceChip(
                label: outcome.label,
                selected: outcome == _outcome,
                onSelected: () => setState(() => _outcome = outcome),
              ),
          ],
        ),
        AppTextField(
          label: 'Compte rendu',
          placeholder: 'Impressions du prospect, suites à donner…',
          controller: _text,
          maxLines: 5,
          maxLength: VisitReportInput.textMax,
          errorText: _error,
          keyboardType: TextInputType.multiline,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
      ],
    );
  }
}
