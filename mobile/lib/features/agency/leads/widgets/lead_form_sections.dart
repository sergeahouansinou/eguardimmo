import 'package:flutter/material.dart';

import '../../kit/kit_fields.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';
import '../models/lead_enums.dart';
import '../models/lead_listing_option.dart';
import 'lead_atoms.dart';
import 'lead_icons.dart';

const _slotChoices = ['Cette semaine', 'Semaine prochaine', 'Flexible'];

class const LeadListingField({
  super.key,
  required final LeadListingOption? listing,
  required final String? error,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final chosen = listing;
    return KitFieldRow(
      label: 'Propriété',
      required: true,
      error: error,
      child: Semantics(
        button: true,
        label: 'Propriété',
        value: chosen?.title,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              spacing: 10,
              children: [
                if (chosen != null)
                  const LeadThumb()
                else
                  SizedBox.square(
                    dimension: 24,
                    child: Icon(
                      LeadIcons.home,
                      size: 20,
                      color: KitColors.accentDark,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chosen?.title ?? 'Sélectionner une propriété',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.title.copyWith(fontSize: 13),
                      ),
                      Text(
                        chosen == null
                            ? 'Annonce rattachée à la demande'
                            : chosen.city ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.tiny,
                      ),
                    ],
                  ),
                ),
                Icon(LeadIcons.select, size: 16, color: KitColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const LeadSourceField({
  super.key,
  required final LeadSource selected,
  required final ValueChanged<LeadSource> onSelected,
}) extends StatelessWidget {
  Future<void> _pick(BuildContext context) async {
    final picked = await showKitSheet<LeadSource>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitSheetTitle('Source'),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final source in LeadSource.choices)
                    KitSheetOption(
                      label: source.label,
                      selected: source == selected,
                      onTap: () => Navigator.of(sheet).pop(source),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) => KitFieldColumn(
    label: 'Source',
    child: KitPickField(
      value: selected.label,
      placeholder: 'Choisir une source',
      trailing: KitIcons.chevronDown,
      semanticLabel: 'Source',
      onTap: () => _pick(context),
    ),
  );
}

class const LeadSlotField({
  super.key,
  required final TextEditingController controller,
  required final String error,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitFieldColumn(
    label: 'Créneau de visite souhaité',
    required: true,
    error: error.isEmpty ? null : error,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        LeadChipRow(
          chips: [
            for (final choice in _slotChoices)
              LeadChip(
                label: choice,
                selected: controller.text.trim() == choice,
                onTap: () {
                  controller.text = choice;
                  onChanged(choice);
                },
              ),
          ],
        ),
        KitTextField(
          controller: controller,
          hint: 'Ex. samedi 28 nov., 10 h–11 h',
          semanticLabel: 'Créneau de visite souhaité',
          invalid: error.isNotEmpty,
          maxLength: 120,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

class const LeadMessageField({
  super.key,
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitFieldColumn(
    label: 'Message',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitTextField(
          controller: controller,
          hint: 'Message du prospect (optionnel)…',
          semanticLabel: 'Message',
          maxLines: 3,
          maxLength: 1000,
          capitalization: TextCapitalization.sentences,
          onChanged: onChanged,
        ),
        Text(
          '${controller.text.length} / 1000',
          textAlign: TextAlign.right,
          style: KitText.tiny,
        ),
      ],
    ),
  );
}

class const LeadMoreLink({super.key, required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ajouter des détails · 2 champs facultatifs',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          spacing: 8,
          children: [
            Icon(LeadIcons.more, size: 18, color: KitColors.accentDark),
            Expanded(
              child: Text(
                'Ajouter des détails · 2 champs facultatifs',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: KitColors.accentDark,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
