import 'package:flutter/material.dart';

import '../../../../core/widgets/date_wheel.dart';
import '../../forms/select_field.dart';
import '../../planning/models/date_input.dart';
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
      return PlancheNote(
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

class const ContractPropertyField({
  super.key,
  required final List<PropertyOption> properties,
  required final String? selectedId,
  required final ValueChanged<String?> onSelected,
}) extends StatelessWidget {
  static const general = 'Aucune (contrat général)';

  @override
  Widget build(BuildContext context) {
    final current = [
      for (final property in properties)
        if (property.id == selectedId) property.name,
    ].firstOrNull;
    return PlancheSelectField(
      value: current ?? general,
      semanticLabel: 'Propriété',
      onTap: () async {
        final picked = await showSelectSheet<String?>(
          context,
          title: 'Propriété',
          selected: selectedId,
          options: [
            const SelectOption(value: null, label: general),
            for (final property in properties)
              SelectOption(value: property.id, label: property.name),
          ],
        );
        if (picked != null) onSelected(picked.value);
      },
    );
  }
}

class const ContractFrequencyField({
  super.key,
  required final ContractFrequency selected,
  required final ValueChanged<ContractFrequency> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheSelectField(
    value: selected.label,
    semanticLabel: 'Fréquence',
    onTap: () async {
      final picked = await showSelectSheet<ContractFrequency>(
        context,
        title: 'Fréquence',
        selected: selected,
        options: [
          for (final frequency in ContractFrequency.values)
            SelectOption(value: frequency, label: frequency.label),
        ],
      );
      if (picked != null) onSelected(picked.value);
    },
  );
}

/// Jour « JJ/MM/AAAA » choisi aux roulettes.
class const ContractDateField({
  super.key,
  required final String label,
  required final String value,
  required final ValueChanged<String> onChanged,
  final bool invalid = false,
  final bool clearable = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: PlancheSelectField(
          value: value,
          placeholder: 'JJ/MM/AAAA',
          semanticLabel: label,
          invalid: invalid,
          onTap: () async {
            final picked = await showWheelDate(
              context: context,
              helpText: label,
              initialDate: DateInput.parse(value),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100, 12, 31),
            );
            if (picked != null) onChanged(DateInput.format(picked));
          },
        ),
      ),
      if (clearable && value.isNotEmpty)
        PlancheHeaderAction(
          icon: PlancheIcons.close,
          tooltip: 'Effacer : $label',
          onPressed: () => onChanged(''),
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
