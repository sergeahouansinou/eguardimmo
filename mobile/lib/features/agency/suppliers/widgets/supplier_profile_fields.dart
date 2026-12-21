import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/trade_term.dart';

String? validatePaymentDays(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final days = RegExp(r'^\d{1,3}$').hasMatch(text) ? int.parse(text) : null;
  return days == null || days > 365
      ? 'Saisissez un nombre entier entre 0 et 365.'
      : null;
}

/// Métiers, préférence, délai de paiement et note interne d'un prestataire.
class const SupplierProfileFields({
  super.key,
  required final List<TradeTerm> terms,
  required final Set<String> trades,
  required final ValueChanged<String> onToggleTrade,
  required final bool preferred,
  required final ValueChanged<bool> onPreferred,
  required final TextEditingController payment,
  required final TextEditingController note,
  required final Map<String, List<String>> serverErrors,
}) extends StatelessWidget {
  String? _server(List<String> keys) {
    for (final key in keys) {
      final message = serverErrors[key]?.firstOrNull;
      if (message != null) return message;
    }
    return null;
  }

  List<TradeTerm> get _choices {
    final known = {for (final term in terms) term.id};
    return [
      for (final term in terms)
        if (term.selectable || trades.contains(term.id)) term,
      for (final id in trades)
        if (!known.contains(id))
          TradeTerm(id: id, label: TradeTerm.inactiveLabel, selectable: false),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tradeError = serverErrors.entries
        .where((entry) => entry.key.startsWith('trade_term_ids'))
        .map((entry) => entry.value.firstOrNull)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        const SectionLabel(title: 'Métiers'),
        ChoiceWrap(
          children: [
            for (final term in _choices)
              AppChoiceChip(
                label: term.label,
                selected: trades.contains(term.id),
                onSelected: () => onToggleTrade(term.id),
              ),
          ],
        ),
        if (tradeError != null)
          Text(
            tradeError,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        const SectionLabel(title: 'Conditions'),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Prestataire préféré'),
          subtitle: const Text('Mis en avant dans les listes de prestataires'),
          value: preferred,
          onChanged: onPreferred,
        ),
        AppTextField(
          label: 'Délai de paiement (jours)',
          placeholder: 'Ex. : 30',
          controller: payment,
          keyboardType: TextInputType.number,
          validator: (value) =>
              validatePaymentDays(value) ?? _server(['payment_terms_days']),
        ),
        const SectionLabel(title: 'Note interne'),
        AppTextField(
          label: 'Note visible de l’équipe uniquement (facultatif)',
          placeholder: 'Ex. : intervient sous 24 h pour les fuites',
          controller: note,
          maxLines: 3,
          maxLength: 500,
          validator: (_) => _server(['internal_note']),
        ),
      ],
    );
  }
}
