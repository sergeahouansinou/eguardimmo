import 'package:flutter/material.dart';

import '../../forms/select_field.dart';
import '../../properties/widgets/multi_select_field.dart';
import '../../shared/planche/planche.dart';
import '../models/trade_term.dart';

class const SupplierTradesField({
  super.key,
  required final List<TradeTerm> terms,
  required final Set<String> selected,
  required final ValueChanged<String> onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final chosen = [
      for (final term in terms)
        if (selected.contains(term.id)) term.label,
    ].join(', ');
    return PlancheSelectField(
      value: chosen,
      placeholder: 'Choisir les métiers',
      semanticLabel: 'Métiers',
      onTap: () => showMultiSelectSheet<String>(
        context,
        title: 'Métiers',
        options: [
          for (final term in terms)
            SelectOption(value: term.id, label: term.label),
        ],
        selected: selected,
        onToggle: onToggle,
      ),
    );
  }
}
