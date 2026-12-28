import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../models/amount_parser.dart';

/// Champ de montant : la devise vient du serveur (jamais choisie ici) et la
/// valeur lue est un entier en unités mineures, `null` si la saisie est
/// vide ou invalide.
class const AmountField({
  super.key,
  required final TextEditingController controller,
  required final String currency,
  final String label = 'Montant',
  final bool required = true,
  final int? maxMinor,
  final String? errorText,
  final bool signed = false,
}) extends StatelessWidget {
  static int? read(TextEditingController controller, String currency) =>
      AmountParser.parse(controller.text, currency: currency);

  @override
  Widget build(BuildContext context) {
    final decimals = Formatters.decimalsFor(currency);
    final symbol = Formatters.money(
      0,
      currency: currency,
    ).replaceAll(RegExp(r'[\d\s\u00a0\u202f,.]'), '');
    return AppTextField(
      label: '$label ($symbol)',
      placeholder: decimals == 0 ? 'Ex. 150000' : 'Ex. 850,00',
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(
        decimal: decimals > 0,
        signed: signed,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(signed ? r'[\d\s.,-]' : r'[\d\s.,]'),
        ),
      ],
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return required ? 'Montant obligatoire' : null;
        final minor = signed
            ? AmountParser.parseSigned(text, currency: currency)
            : AmountParser.parse(text, currency: currency);
        if (minor == null) return 'Montant invalide';
        if (!signed && minor <= 0) return 'Le montant doit être positif';
        if (maxMinor != null && minor > maxMinor!) {
          return 'Au plus ${Formatters.money(maxMinor!, currency: currency)}';
        }
        return null;
      },
      errorText: errorText,
    );
  }
}
