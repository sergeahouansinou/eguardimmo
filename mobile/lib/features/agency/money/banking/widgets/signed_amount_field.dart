import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../models/amount_parser.dart';

/// Montant qui peut être nul ou négatif (solde bancaire) : la valeur lue est
/// en unités mineures signées, `null` si la saisie est vide ou invalide.
class SignedAmountController() {
  final TextEditingController text = TextEditingController();
  bool negative = false;

  int? read(String currency) {
    final minor = AmountParser.parse(text.text, currency: currency);
    if (minor == null) return null;
    return negative ? -minor : minor;
  }

  void dispose() => text.dispose();
}

class const SignedAmountField({
  super.key,
  required final SignedAmountController controller,
  required final String currency,
  required final String label,
  required final VoidCallback onChanged,
  final bool required = true,
  final String? errorText,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final decimals = Formatters.decimalsFor(currency);
    final symbol = Formatters.money(
      0,
      currency: currency,
    ).replaceAll(RegExp(r'[\d\s\u00a0\u202f,.]'), '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        AppTextField(
          label: '$label ($symbol)',
          placeholder: decimals == 0 ? 'Ex. 1500000' : 'Ex. 12500,00',
          controller: controller.text,
          keyboardType: TextInputType.numberWithOptions(decimal: decimals > 0),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d\s.,]')),
          ],
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return required ? 'Montant obligatoire' : null;
            return AmountParser.parse(text, currency: currency) == null
                ? 'Montant invalide'
                : null;
          },
          errorText: errorText,
        ),
        ChoiceWrap(
          children: [
            AppChoiceChip(
              label: 'Créditeur',
              selected: !controller.negative,
              onSelected: () {
                controller.negative = false;
                onChanged();
              },
            ),
            AppChoiceChip(
              label: 'Débiteur',
              selected: controller.negative,
              onSelected: () {
                controller.negative = true;
                onChanged();
              },
            ),
          ],
        ),
      ],
    );
  }
}
