import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../models/detail_commands.dart';
import '../models/visit.dart';
import 'date_field.dart';

final _phone = RegExp(r'^[0-9+().\s-]{6,32}$');

/// Planification ou contre-proposition : une date (aujourd'hui ou après) et un
/// créneau parmi trois, jamais une heure précise.
class const VisitSheet({
  super.key,
  final InterventionVisit? initial,
  final String? prefilledPhone,
}) extends StatefulWidget {
  @override
  State<VisitSheet> createState() => _VisitSheetState();
}

class _VisitSheetState() extends State<VisitSheet> {
  late final _name = TextEditingController(
    text: widget.initial?.contactName ?? '',
  );
  late final _phoneField = TextEditingController(
    text: widget.initial?.contactPhone ?? widget.prefilledPhone ?? '',
  );
  late DateTime? _date = widget.initial == null
      ? null
      : (widget.initial!.scheduledOn.isBefore(dayOf(DateTime.now()))
            ? null
            : widget.initial!.scheduledOn);
  late VisitSlot _slot = widget.initial?.slot ?? VisitSlot.morning;
  late bool _presence = widget.initial?.presenceRequired ?? false;
  String? _dateError;
  String? _phoneError;

  @override
  void dispose() {
    _name.dispose();
    _phoneField.dispose();
    super.dispose();
  }

  void _submit() {
    final phone = _phoneField.text.trim();
    final dateError = _date == null ? 'Choisissez la date de la visite.' : null;
    final phoneError = phone.isNotEmpty && !_phone.hasMatch(phone)
        ? 'Numéro invalide (chiffres, +, espaces, 6 à 32 caractères).'
        : null;
    if (dateError != null || phoneError != null) {
      setState(() {
        _dateError = dateError;
        _phoneError = phoneError;
      });
      return;
    }
    Navigator.of(context).pop(
      VisitCommand(
        scheduledOn: _date!,
        slot: _slot,
        presenceRequired: _presence,
        contactName: _name.text.trim(),
        contactPhone: phone,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = dayOf(DateTime.now());
    return FormSheet(
      title: widget.initial == null
          ? 'Planifier une visite'
          : 'Contre-proposer une visite',
      onSubmit: _submit,
      children: [
        DateField(
          label: 'Date',
          value: _date,
          firstDate: today,
          lastDate: DateTime(today.year + 2, today.month, today.day),
          error: _dateError,
          onChanged: (date) => setState(() {
            _date = date;
            _dateError = null;
          }),
        ),
        ChoiceWrap(
          children: [
            for (final slot in VisitSlot.values)
              AppChoiceChip(
                label: slot.label,
                selected: slot == _slot,
                onSelected: () => setState(() => _slot = slot),
              ),
          ],
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _presence,
          onChanged: (value) => setState(() => _presence = value ?? false),
          title: const Text('Présence requise'),
        ),
        AppTextField(
          label: 'Contact sur place (facultatif)',
          placeholder: 'Ex. : gardien, locataire',
          controller: _name,
          maxLength: 120,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              label: 'Téléphone du contact (facultatif)',
              placeholder: 'Ex. : 06 12 34 56 78',
              controller: _phoneField,
              keyboardType: TextInputType.phone,
              maxLength: 32,
            ),
            if (_phoneError case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ],
    );
  }
}
