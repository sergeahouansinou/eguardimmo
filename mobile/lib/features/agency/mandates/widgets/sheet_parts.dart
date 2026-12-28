import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/date_wheel.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_fields.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';
import 'mandate_icons.dart';

/// Feuille de la maquette : titre, champs défilants, puis « Retour » et
/// l'action principale côte à côte.
class const MandateSheet({
  super.key,
  required final String title,
  required final List<Widget> children,
  required final String confirmLabel,
  required final VoidCallback? onConfirm,
  final bool danger = false,
  final bool busy = false,
  final String cancelLabel = 'Retour',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KitSheetTitle(title),
      Flexible(child: KitSheetBody(children: children)),
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Center(
                child: KitTextButton(
                  label: cancelLabel,
                  onPressed: busy ? null : () => Navigator.of(context).pop(),
                ),
              ),
            ),
            Expanded(
              child: KitButton(
                label: confirmLabel,
                danger: danger,
                busy: busy,
                expanded: true,
                onPressed: onConfirm,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Message d'erreur en pied de groupe de champs (.err dans .fset).
class const SheetError({super.key, required final String message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(message, style: KitText.error),
    ),
  );
}

final _dateFormat = DateFormat('dd/MM/yyyy');

/// Champ date : « jj/mm/aaaa » tant que rien n'est choisi, sélecteur natif.
class const MandateDateField({
  super.key,
  required final DateTime? value,
  required final ValueChanged<DateTime> onChanged,
  required final DateTime first,
  required final DateTime last,
  required final String label,
  final DateTime? initial,
  final bool invalid = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitPickField(
    value: value == null ? null : _dateFormat.format(value!),
    placeholder: 'jj/mm/aaaa',
    invalid: invalid,
    trailing: MandateIcons.calendar,
    semanticLabel: label,
    onTap: () async {
      final start = value ?? initial ?? DateTime.now();
      final picked = await showWheelDate(
        context: context,
        initialDate: start.isBefore(first)
            ? first
            : (start.isAfter(last) ? last : start),
        firstDate: first,
        lastDate: last,
        helpText: label,
      );
      if (picked != null) onChanged(picked);
    },
  );
}

/// Saisie décimale avec son unité à droite (.unit).
class const UnitField({
  super.key,
  required final TextEditingController controller,
  required final String unit,
  required final String hint,
  required final String label,
  final bool invalid = false,
  final bool integer = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: KitTextField(
      controller: controller,
      hint: hint,
      invalid: invalid,
      keyboardType: integer
          ? TextInputType.number
          : const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(integer ? r'[0-9]' : r'[0-9.,]'),
        ),
      ],
      suffix: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(unit, style: KitText.body.copyWith(color: KitColors.muted)),
      ),
    ),
  );
}

/// Valeur décimale saisie (« 7,5 » ou « 7.5 ») ; null si illisible.
double? parseDecimal(String input) =>
    double.tryParse(input.trim().replaceAll(',', '.'));

/// Ligne clé-valeur d'une feuille ; `bold` met aussi le libellé en gras.
class const SheetKeyValue({
  super.key,
  required final String label,
  required final String value,
  final bool bold = false,
  final bool last = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label : $value',
    excludeSemantics: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: KitColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                  color: KitColors.muted,
                ),
              ),
            ),
            Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                height: 20 / 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: KitColors.text,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
