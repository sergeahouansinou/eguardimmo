import 'package:flutter/material.dart';

import '../../../forms/select_field.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_attestation_tabs.dart';
import '../list/lease_select.dart';

/// Choix du type d'attestation ; un type non délivrable est signalé dans la
/// feuille mais reste consultable.
class const AttestationSelect({
  super.key,
  required final AttestationTab selected,
  required final bool Function(AttestationTab tab) available,
  required final ValueChanged<AttestationTab> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: KitLayout.gutter),
    child: LeaseSelect<AttestationTab>(
      label: 'Type d’attestation',
      options: [
        for (final tab in AttestationTab.values)
          SelectOption(
            value: tab,
            label: tab.label,
            hint: available(tab) ? null : 'Indisponible',
          ),
      ],
      selected: selected,
      onSelected: onSelected,
    ),
  );
}
