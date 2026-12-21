import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../widgets/amount_field.dart';
import '../models/commands.dart';
import '../models/fee_simulation.dart';
import '../models/owner_funds_enums.dart';
import '../models/percent_parser.dart';

/// Saisie d'un barème d'honoraires à simuler ; part des conditions du mandat.
class const SimulationForm({
  super.key,
  required final List<FeeMandate> mandates,
  required final bool busy,
  required final ValueChanged<FeeSimulationCommand> onSimulate,
  final String? error,
}) extends StatefulWidget {
  @override
  State<SimulationForm> createState() => _SimulationFormState();
}

class _SimulationFormState() extends State<SimulationForm> {
  final _rate = TextEditingController();
  final _flat = TextEditingController();
  final _minimum = TextEditingController();
  FeeMandate? _mandate;
  FeeKind _kind = FeeKind.percentage;
  FeeBase _base = FeeBase.rent;
  FeeTaxMode _taxMode = FeeTaxMode.exclTax;
  int _months = 3;
  String? _error;

  @override
  void dispose() {
    _rate.dispose();
    _flat.dispose();
    _minimum.dispose();
    super.dispose();
  }

  String _plain(int minor, String currency) =>
      Formatters.decimalsFor(currency) == 0
      ? '$minor'
      : (minor / 100).toStringAsFixed(2).replaceAll('.', ',');

  void _pick(FeeMandate mandate) => setState(() {
    _mandate = mandate;
    _kind = mandate.kind ?? FeeKind.percentage;
    _base = mandate.base ?? FeeBase.rent;
    _taxMode = mandate.taxMode ?? FeeTaxMode.exclTax;
    _rate.text = mandate.basisPoints == null
        ? ''
        : PercentParser.format(mandate.basisPoints!);
    _flat.text = mandate.flatAmount == null
        ? ''
        : _plain(mandate.flatAmount!.minor, mandate.currency);
    _minimum.text = mandate.minimum == null
        ? ''
        : _plain(mandate.minimum!.minor, mandate.currency);
    _error = null;
  });

  void _submit() {
    final mandate = _mandate;
    if (mandate == null) {
      setState(() => _error = 'Choisissez un mandat.');
      return;
    }
    int? basisPoints;
    int? flat;
    if (_kind == FeeKind.percentage) {
      basisPoints = PercentParser.toBasisPoints(_rate.text);
      if (basisPoints == null) {
        setState(() => _error = 'Taux invalide : saisissez 0 à 100 %.');
        return;
      }
    } else {
      flat = AmountField.read(_flat, mandate.currency);
      if (flat == null || flat <= 0) {
        setState(() => _error = 'Saisissez le montant du forfait.');
        return;
      }
    }
    final minimum = _minimum.text.trim().isEmpty
        ? 0
        : AmountField.read(_minimum, mandate.currency);
    if (minimum == null) {
      setState(() => _error = 'Minimum de perception invalide.');
      return;
    }
    setState(() => _error = null);
    widget.onSimulate(
      FeeSimulationCommand(
        mandateId: mandate.id,
        kind: _kind,
        basisPoints: basisPoints,
        flatMinor: flat,
        base: _base,
        minimumMinor: minimum,
        taxMode: _taxMode,
        months: _months,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mandate = _mandate;
    final message = _error ?? widget.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mandat', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        ChoiceWrap(
          children: [
            for (final item in widget.mandates)
              AppChoiceChip(
                label: '${item.mandantName} · ${item.reference}',
                selected: item.id == mandate?.id,
                onSelected: () => _pick(item),
              ),
          ],
        ),
        if (mandate != null) ...[
          const SizedBox(height: AppSpacing.lg),
          ChoiceWrap(
            children: [
              for (final kind in FeeKind.values)
                AppChoiceChip(
                  label: kind.label,
                  selected: kind == _kind,
                  onSelected: () => setState(() => _kind = kind),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (_kind == FeeKind.percentage)
            AppTextField(
              label: 'Taux (%)',
              placeholder: 'Ex. 8 ou 7,5',
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            )
          else
            AmountField(
              controller: _flat,
              currency: mandate.currency,
              label: 'Forfait mensuel',
            ),
          const SizedBox(height: AppSpacing.md),
          AmountField(
            controller: _minimum,
            currency: mandate.currency,
            label: 'Minimum de perception',
            required: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Base de calcul', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          ChoiceWrap(
            children: [
              for (final base in FeeBase.values)
                AppChoiceChip(
                  label: base.label,
                  selected: base == _base,
                  onSelected: () => setState(() => _base = base),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Taxe', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          ChoiceWrap(
            children: [
              for (final mode in FeeTaxMode.values)
                AppChoiceChip(
                  label: mode.label,
                  selected: mode == _taxMode,
                  onSelected: () => setState(() => _taxMode = mode),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Mois comparés', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          ChoiceWrap(
            children: [
              for (final months in const [1, 3, 6, 12])
                AppChoiceChip(
                  label: '$months mois',
                  selected: months == _months,
                  onSelected: () => setState(() => _months = months),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (message != null) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: 'Simuler',
            expanded: true,
            loading: widget.busy,
            onPressed: widget.busy ? null : _submit,
          ),
        ],
      ],
    );
  }
}
