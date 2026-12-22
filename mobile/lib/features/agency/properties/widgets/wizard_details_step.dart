import 'package:flutter/material.dart';

import '../../ui/ag_controls.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_style.dart';
import '../../visits/listings/models/listing_enums.dart';
import '../viewmodels/property_wizard_viewmodel.dart';
import 'wizard_input.dart';
import 'wizard_number_formatter.dart';

class const WizardDetailsStep({
  super.key,
  required final PropertyWizardViewModel wizard,
  required final Map<String, String> errors,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final form = wizard.form;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (form.kind.hasUnit)
          AgFieldBlock(
            label: 'Catégorie de l’annonce',
            child: AgSegments<ListingCategory>(
              label: 'Catégorie de l’annonce',
              options: [
                for (final category in ListingCategory.values)
                  (category, category.label),
              ],
              selected: form.category,
              onSelected: (category) {
                form.category = category;
                wizard.changed();
              },
            ),
          ),
        AgFormGroup(
          children: [
            if (wizard.isEdit)
              AgFieldRow(
                label: 'Type de propriété',
                child: Text(form.kind.label, style: AgText.of(14, 20)),
              ),
            WizardInput(
              label: 'Adresse',
              required: true,
              hint: 'Ex : 12 rue Émile Zola',
              initial: form.line1,
              error: errors['line1'],
              onChanged: (value) {
                form.line1 = value;
                wizard.edited('line1');
              },
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Split(
                    label: 'Code postal',
                    initial: form.postal,
                    hint: 'Ex : 94450',
                    invalid: errors['postal'] != null,
                    keyboard: TextInputType.number,
                    onChanged: (value) {
                      form.postal = value;
                      wizard.edited('postal');
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Split(
                    label: 'Ville',
                    initial: form.city,
                    hint: 'Ex : Limeil-Brévannes',
                    invalid: errors['city'] != null,
                    onChanged: (value) {
                      form.city = value;
                      wizard.edited('city');
                    },
                  ),
                ),
              ],
            ),
            if (errors['postal'] case final message?)
              AgFieldError(message: message),
            if (errors['city'] case final message?)
              AgFieldError(message: message),
            WizardInput(
              label: 'Titre',
              required: true,
              hint: 'Ex : Appartement lumineux',
              initial: form.title,
              error: errors['title'],
              onChanged: (value) {
                form.title = value;
                wizard.edited('title');
              },
            ),
            if (form.kind.hasUnit)
              WizardInput(
                label: 'Superficie (m²)',
                required: true,
                hint: 'Ex : 85,5',
                initial: form.area,
                error: errors['area'],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: WizardNumberFormatter.decimal,
                onChanged: (value) {
                  form.area = value;
                  wizard.edited('area');
                },
              ),
          ],
        ),
      ],
    );
  }
}

class const _Split({
  required final String label,
  required final String initial,
  required final String hint,
  required final bool invalid,
  required final ValueChanged<String> onChanged,
  final TextInputType? keyboard,
}) extends StatefulWidget {
  @override
  State<_Split> createState() => _SplitState();
}

class _SplitState() extends State<_Split> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AgFieldLabel(
          text: widget.label,
          required: true,
          style: AgText.of(
            11,
            14,
            weight: FontWeight.w500,
            color: AgColors.muted,
          ),
        ),
        AgInlineInput(
          controller: _controller,
          hint: widget.hint,
          semanticLabel: widget.label,
          invalid: widget.invalid,
          keyboardType: widget.keyboard,
          onChanged: widget.onChanged,
          height: 30,
        ),
      ],
    ),
  );
}
