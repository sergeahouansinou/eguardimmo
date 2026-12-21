import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../forms/number_input.dart';
import '../../models/lease_detail.dart';
import '../../services/leases_service.dart';
import '../form/lease_text_field.dart';

class TermAmountInputs() {
  final Map<String, String> texts = {};
  final Map<String, int> bumps = {};

  int decimals(String currency) => Formatters.decimalsFor(currency);

  List<TermChange>? changes(List<LeaseTerm> terms, String currency) {
    final result = <TermChange>[];
    for (final term in terms) {
      final text = (texts[term.id] ?? '').trim();
      if (text.isEmpty) continue;
      final minor = NumberInput.minor(text, decimals: decimals(currency));
      if (minor == null || minor <= 0) return null;
      if (minor == term.amount.minor) continue;
      result.add(TermChange(componentTermId: term.id, amount: minor));
    }
    return result;
  }

  String? invalidLabel(List<LeaseTerm> terms, String currency) {
    for (final term in terms) {
      final text = (texts[term.id] ?? '').trim();
      if (text.isEmpty) continue;
      final minor = NumberInput.minor(text, decimals: decimals(currency));
      if (minor == null || minor <= 0) return term.component.name;
    }
    return null;
  }
}

class const TermAmountFields({
  super.key,
  required final List<LeaseTerm> terms,
  required final String currency,
  required final TermAmountInputs inputs,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final decimals = Formatters.decimalsFor(currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        for (final term in terms)
          LeaseTextField(
            key: ValueKey('${term.id}|${inputs.bumps[term.id] ?? 0}'),
            label:
                '${term.component.name} (actuel : ${Formatters.money(term.amount.minor, currency: currency)})',
            placeholder: decimals == 0 ? '850' : '850,00',
            initial: inputs.texts[term.id] ?? '',
            keyboardType: decimalKeyboard,
            onChanged: (text) => inputs.texts[term.id] = text,
          ),
      ],
    );
  }
}
