import 'package:flutter/material.dart';

import '../../ui/ag_controls.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_style.dart';
import '../viewmodels/property_wizard_viewmodel.dart';
import 'wizard_input.dart';
import 'wizard_number_formatter.dart';

class const WizardPriceStep({
  super.key,
  required final PropertyWizardViewModel wizard,
  required final Map<String, String> errors,
}) extends StatelessWidget {
  static const monthly = 'Au mois';
  static const nightly = 'À la nuitée';
  static const _money = TextInputType.numberWithOptions(decimal: true);

  @override
  Widget build(BuildContext context) {
    final form = wizard.form;
    final unit = form.monthly ? 'mois' : 'nuit';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AgFieldBlock(
          label: 'Type de tarification',
          child: wizard.kindLocked
              ? Text(form.monthly ? monthly : nightly, style: AgText.of(14, 20))
              : AgSegments<bool>(
                  label: 'Type de tarification',
                  options: const [(true, monthly), (false, nightly)],
                  selected: form.monthly,
                  onSelected: (value) {
                    form.monthly = value;
                    wizard
                      ..edited('price')
                      ..edited('minNights')
                      ..changed();
                  },
                ),
        ),
        AgFormGroup(
          children: [
            WizardInput(
              label: 'Prix (${wizard.currency} / $unit)',
              required: true,
              hint: 'Ex : 750',
              initial: form.price,
              error: errors['price'],
              keyboardType: _money,
              inputFormatters: WizardNumberFormatter.decimal,
              onChanged: (value) {
                form.price = value;
                wizard.edited('price');
              },
            ),
            WizardInput(
              label: 'Dépôt de garantie (${wizard.currency})',
              hint: 'Facultatif',
              initial: form.deposit,
              error: errors['deposit'],
              keyboardType: _money,
              inputFormatters: WizardNumberFormatter.decimal,
              onChanged: (value) {
                form.deposit = value;
                wizard.edited('deposit');
              },
            ),
            if (!form.monthly)
              WizardInput(
                label: 'Séjour minimum (nuits)',
                required: true,
                hint: 'Ex : 2',
                initial: form.minNights,
                error: errors['minNights'],
                keyboardType: TextInputType.number,
                inputFormatters: WizardNumberFormatter.digits,
                onChanged: (value) {
                  form.minNights = value;
                  wizard.edited('minNights');
                },
              ),
          ],
        ),
      ],
    );
  }
}
