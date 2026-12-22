import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_button.dart';
import '../../forms/date_field.dart';
import '../models/case_commands.dart';
import '../models/recovery_enums.dart';
import 'field_set.dart';
import 'recovery_controls.dart';
import 'recovery_style.dart';

/// Action manuelle du dossier : appel, courriel, visite, plan d'apurement…
/// Le serveur refuse une date future ou antérieure à l'ouverture.
class const ActSheet({
  super.key,
  required final DateTime today,
  required final DateTime openedOn,
}) extends StatefulWidget {
  @override
  State<ActSheet> createState() => _ActSheetState();
}

class _ActSheetState() extends State<ActSheet> {
  final _note = TextEditingController();
  final _reference = TextEditingController();
  ActType _type = ActType.call;
  late DateTime? _day = widget.today;
  bool _plan = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _submit() {
    final day = _day;
    if (day == null || day.isAfter(widget.today)) {
      setState(
        () => _error =
            'La date doit être renseignée et ne peut pas être dans le futur.',
      );
      return;
    }
    Navigator.of(context).pop(
      ActCommand(
        type: _type,
        performedOn: day,
        note: _note.text.trim(),
        reference: _reference.text.trim(),
        startPlan: _type == ActType.paymentPlan && _plan,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Ajouter une action',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        FieldSet(
          children: [
            FieldBlock(
              label: 'Type',
              required: true,
              child: PillScroller(
                children: [
                  for (final type in ActType.manualTypes)
                    ChoicePill(
                      label: actLabel(type),
                      selected: type == _type,
                      onSelected: () => setState(() {
                        _type = type;
                        _error = null;
                      }),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: DateField(
                label: 'Réalisée le',
                value: _day,
                firstDate: widget.openedOn,
                lastDate: widget.today,
                errorText: _error != null && _day == null
                    ? 'Date obligatoire'
                    : null,
                onChanged: (day) => setState(() {
                  _day = day;
                  _error = null;
                }),
              ),
            ),
            FieldInline(
              label: 'Note (facultatif)',
              child: FieldText(
                controller: _note,
                placeholder: 'Observations, contexte…',
                maxLength: 500,
              ),
            ),
            FieldInline(
              label: 'Référence (facultatif)',
              child: FieldText(
                controller: _reference,
                placeholder: 'N° d’acte, de courrier…',
                maxLength: 120,
              ),
            ),
            if (_type == ActType.paymentPlan)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: MergeSemantics(
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          'Passer le dossier en plan d’apurement',
                          style: Theme.of(context).textTheme.bodyLarge!
                              .copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Switch(
                        value: _plan,
                        activeTrackColor: p.primary,
                        onChanged: (value) => setState(() => _plan = value),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (_error case final message?) FieldError(message: message),
        AppButton(
          label: 'Enregistrer l’action',
          expanded: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}
