import 'package:flutter/material.dart';

import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../models/place_draft.dart';
import '../models/place_models.dart';

class const PlacePickedSheet({
  super.key,
  required final PlaceDraft draft,
  required final TextEditingController name,
  required final String? nameError,
  required final VoidCallback onClose,
  required final VoidCallback onUse,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Adresse choisie',
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AgColors.background,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E14202A),
            offset: Offset(0, 8),
            blurRadius: 28,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const Center(
              child: SizedBox(
                width: 40,
                height: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AgColors.sheetHandle,
                    borderRadius: BorderRadius.all(Radius.circular(2)),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('Adresse choisie', style: AgText.sheetTitle),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(8, 0),
                  child: IconButton(
                    tooltip: 'Fermer',
                    onPressed: onClose,
                    icon: const Icon(
                      AgIcons.close,
                      size: 20,
                      color: AgColors.accent,
                    ),
                  ),
                ),
              ],
            ),
            AgFormGroup(
              children: [
                AgFieldRow(
                  label: 'Nom de la place',
                  required: true,
                  error: nameError,
                  child: AgInlineInput(
                    controller: name,
                    hint: 'Ex : Résidence Les Palmiers',
                    semanticLabel: 'Nom de la place',
                    invalid: nameError != null,
                  ),
                ),
              ],
            ),
            AgFormGroup(
              children: [
                _KeyValue(label: 'Pays', value: countryLabel(draft.country)),
                _KeyValue(label: 'Rue', value: _orDash(draft.line1)),
                _KeyValue(
                  label: 'Code postal',
                  value: _orDash(draft.postalCode),
                ),
                _KeyValue(label: 'Ville', value: _orDash(draft.city)),
              ],
            ),
            Row(
              children: [
                AgDockButton(
                  label: 'Utiliser cette adresse',
                  icon: AgIcons.save,
                  onPressed: onUse,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  static String _orDash(String value) => value.trim().isEmpty ? '—' : value;
}

class const _KeyValue({
  required final String label,
  required final String value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Flexible(
          child: Text(label, style: AgText.of(13, 20, color: AgColors.muted)),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AgText.of(13, 20, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
