import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kit/kit_fields.dart';
import '../../kit/kit_style.dart';
import '../display/reservation_format.dart';
import '../models/reservation_form_values.dart';
import 'reservation_date_field.dart';

class const ReservationTravelerFields({
  super.key,
  required final TextEditingController firstName,
  required final TextEditingController lastName,
  required final TextEditingController email,
  required final TextEditingController phone,
  required final bool showPhone,
  required final Map<ReservationField, String> errors,
  required final VoidCallback onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    bool bad(ReservationField field) => errors.containsKey(field);
    return KitFieldGroup(
      children: [
        KitFieldPair(
          leftLabel: 'Prénom',
          leftRequired: true,
          left: KitTextField(
            controller: firstName,
            hint: 'Aïcha',
            semanticLabel: 'Prénom',
            invalid: bad(ReservationField.firstName),
            maxLength: 60,
            capitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onChanged: (_) => onChanged(),
          ),
          rightLabel: 'Nom',
          rightRequired: true,
          right: KitTextField(
            controller: lastName,
            hint: 'Bamba',
            semanticLabel: 'Nom',
            invalid: bad(ReservationField.lastName),
            maxLength: 60,
            capitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onChanged: (_) => onChanged(),
          ),
        ),
        KitFieldRow(
          label: 'E-mail',
          required: true,
          child: KitTextField(
            controller: email,
            hint: 'voyageur@exemple.fr',
            semanticLabel: 'E-mail',
            invalid: bad(ReservationField.email),
            maxLength: 254,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (_) => onChanged(),
          ),
        ),
        if (showPhone)
          KitFieldRow(
            label: 'Téléphone',
            child: KitTextField(
              controller: phone,
              hint: '06 12 34 56 78',
              semanticLabel: 'Téléphone',
              invalid: bad(ReservationField.phone),
              maxLength: 30,
              keyboardType: TextInputType.phone,
              onChanged: (_) => onChanged(),
            ),
          ),
      ],
    );
  }
}

class const ReservationStayFields({
  super.key,
  required final TextEditingController price,
  required final TextEditingController notes,
  required final DateTime? checkIn,
  required final DateTime? checkOut,
  required final DateTime today,
  required final String currency,
  required final bool showNotes,
  required final Map<ReservationField, String> errors,
  required final ValueChanged<DateTime> onCheckIn,
  required final ValueChanged<DateTime> onCheckOut,
  required final VoidCallback onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    bool bad(ReservationField field) => errors.containsKey(field);
    final last = DateTime(today.year + 2, today.month, today.day - 1);
    final earliestDeparture = checkIn == null
        ? today.add(const Duration(days: 1))
        : checkIn!.add(const Duration(days: 1));
    return KitFieldGroup(
      children: [
        KitFieldPair(
          leftLabel: 'Arrivée',
          leftRequired: true,
          left: ReservationDateField(
            value: checkIn,
            label: 'Arrivée',
            first: today,
            last: last,
            invalid: bad(ReservationField.checkIn),
            onChanged: onCheckIn,
          ),
          rightLabel: 'Départ',
          rightRequired: true,
          right: ReservationDateField(
            value: checkOut,
            label: 'Départ',
            first: earliestDeparture,
            last: last.add(const Duration(days: 90)),
            initial: earliestDeparture,
            invalid: bad(ReservationField.checkOut),
            onChanged: onCheckOut,
          ),
        ),
        KitFieldRow(
          label: 'Prix par nuit',
          required: true,
          child: KitTextField(
            controller: price,
            hint: '90',
            semanticLabel: 'Prix par nuit',
            invalid: bad(ReservationField.price),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            onChanged: (_) => onChanged(),
            suffix: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                ReservationFormat.currencySymbol(currency),
                style: KitText.body.copyWith(color: KitColors.muted),
              ),
            ),
          ),
        ),
        if (showNotes)
          KitFieldColumn(
            label: 'Notes',
            child: KitTextField(
              controller: notes,
              hint: 'Heure d’arrivée prévue, demande particulière…',
              semanticLabel: 'Notes',
              invalid: bad(ReservationField.notes),
              maxLines: 3,
              maxLength: 500,
              onChanged: (_) => onChanged(),
            ),
          ),
      ],
    );
  }
}
