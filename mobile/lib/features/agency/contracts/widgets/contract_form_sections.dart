import 'package:flutter/material.dart';

import '../../shared/lookup_models.dart';
import '../../shared/planche/planche.dart';
import '../../suppliers/models/supplier_profile.dart';
import '../models/supplier_contract.dart';

/// Choix du fournisseur (`radiogroup`) : nom, puis « · Suspendu » pour un
/// fournisseur suspendu.
class const ContractSupplierPicker({
  super.key,
  required final List<SupplierProfile> suppliers,
  required final SupplierProfile? selected,
  required final String? error,
  required final ValueChanged<SupplierProfile> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (suppliers.isEmpty) {
      return const PlancheNote(
        text: 'Aucun fournisseur disponible : créez d’abord un fournisseur.',
        icon: PlancheIcons.warning,
        color: PlancheColors.error,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        PlancheRegister(
          children: [
            for (var i = 0; i < suppliers.length; i++)
              PlancheRadioRow(
                title: suppliers[i].status == SupplierStatus.suspended
                    ? '${suppliers[i].name} · Suspendu'
                    : suppliers[i].name,
                selected: suppliers[i].id == selected?.id,
                divider: i < suppliers.length - 1,
                onTap: () => onSelected(suppliers[i]),
              ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              error!,
              style: PlancheText.t3.copyWith(color: PlancheColors.error),
            ),
          ),
      ],
    );
  }
}

class const ContractPropertyChips({
  super.key,
  required final List<PropertyOption> properties,
  required final String? selectedId,
  required final ValueChanged<String?> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheChipRow(
    chips: [
      PlancheChip(
        label: 'Aucune (contrat général)',
        selected: selectedId == null,
        onTap: () => onSelected(null),
      ),
      for (final property in properties)
        PlancheChip(
          label: property.name,
          selected: property.id == selectedId,
          onTap: () => onSelected(property.id),
        ),
    ],
  );
}

class const ContractFrequencyChips({
  super.key,
  required final ContractFrequency selected,
  required final ValueChanged<ContractFrequency> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheChipRow(
    chips: [
      for (final frequency in ContractFrequency.values)
        PlancheChip(
          label: frequency.label,
          selected: frequency == selected,
          onTap: () => onSelected(frequency),
        ),
    ],
  );
}

/// Deux champs côte à côte, l'un sous l'autre quand la place manque
/// (320 px, texte agrandi).
class const ContractFieldPair({
  super.key,
  required final Widget first,
  required final Widget second,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      if (box.maxWidth / scale < 330) {
        return Column(children: [first, second]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          Expanded(child: second),
        ],
      );
    },
  );
}
