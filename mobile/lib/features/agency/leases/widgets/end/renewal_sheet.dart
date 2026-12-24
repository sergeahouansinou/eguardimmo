import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../forms/number_input.dart';
import '../../../kit/kit_controls.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_end_dates.dart';
import '../../services/leases_service.dart';
import '../../viewmodels/lease_renewal_viewmodel.dart';
import 'end_icons.dart';
import 'end_sheet_frame.dart';

/// Feuille « Renouveler le bail » : durée du nouveau terme, loyer et
/// charges, indexation. Elle se ferme avec le message de réussite.
class const RenewalSheet({
  super.key,
  required final LeaseRenewalViewModel viewModel,
}) extends StatefulWidget {
  static const durations = [12, 24, 36, 72];

  @override
  State<RenewalSheet> createState() => _RenewalSheetState();
}

class _RenewalSheetState() extends State<RenewalSheet> {
  late final Lease _lease = widget.viewModel.state.dataOrNull!;
  late final List<LeaseTerm> _inForce = [
    for (final term in _lease.terms)
      if (term.inForce && !term.component.isDeposit) term,
  ];
  late final LeaseTerm? _rent = _inForce
      .where((term) => term.component.isRent)
      .firstOrNull;
  late final LeaseTerm? _charges = _inForce
      .where((term) => (term.component.semanticKey ?? '').startsWith('charges'))
      .firstOrNull;
  late final int _decimals = Formatters.decimalsFor(_lease.currency);
  late final List<int> _options = ({
    ...RenewalSheet.durations,
    _lease.summary.durationMonths,
  }.toList()..sort());
  late int _months = _lease.summary.durationMonths;
  late bool _indexed = _rent?.indexed ?? false;
  late final TextEditingController _rentField = TextEditingController(
    text: _rent == null
        ? ''
        : NumberInput.minorToText(_rent.amount.minor, decimals: _decimals),
  );
  late final TextEditingController _chargesField = TextEditingController(
    text: _charges == null
        ? ''
        : NumberInput.minorToText(_charges.amount.minor, decimals: _decimals),
  );
  String? _error;

  @override
  void dispose() {
    _rentField.dispose();
    _chargesField.dispose();
    super.dispose();
  }

  int? _minor(TextEditingController field) =>
      NumberInput.minor(field.text, decimals: _decimals);

  int get _chargesMinor =>
      _chargesField.text.trim().isEmpty ? 0 : (_minor(_chargesField) ?? -1);

  Future<void> _submit() async {
    final rent = _rent;
    int? rentMinor;
    if (rent != null) {
      rentMinor = _minor(_rentField);
      if (rentMinor == null || rentMinor <= 0) {
        return setState(
          () => _error = 'Indiquez un montant de loyer supérieur à 0.',
        );
      }
    }
    if (_charges != null && _chargesMinor < 0) {
      return setState(() => _error = 'Indiquez un montant de charges valide.');
    }
    final changes = [
      if (rent != null)
        if (rentMinor != rent.amount.minor || _indexed != rent.indexed)
          TermChange(
            componentTermId: rent.component.id,
            amount: rentMinor == rent.amount.minor ? null : rentMinor,
            indexed: _indexed == rent.indexed ? null : _indexed,
          ),
      if (_charges case final charges?)
        if (_chargesMinor != charges.amount.minor)
          TermChange(
            componentTermId: charges.component.id,
            amount: _chargesMinor,
          ),
    ];
    final result = await widget.viewModel.renew(
      durationMonths: _months,
      changes: changes,
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop('Bail renouvelé avec succès');
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  String get _delta {
    final rent = _rent;
    final minor = _minor(_rentField);
    if (rent == null || minor == null || minor <= 0 || rent.amount.minor == 0) {
      return '—';
    }
    final pct = (minor - rent.amount.minor) / rent.amount.minor * 100;
    final text = NumberFormat('0.#', Formatters.locale).format(pct.abs());
    return '${pct < 0 ? '-' : '+'}$text %';
  }

  String get _total {
    final rent = _rent == null ? 0 : _minor(_rentField);
    final charges = _chargesMinor;
    if (rent == null || rent < 0 || charges < 0) return '—';
    return Money(rent + charges, _lease.currency).text;
  }

  @override
  Widget build(BuildContext context) {
    final currentEnd = _lease.summary.endDate;
    final suffix = NumberFormat.simpleCurrency(
      locale: Formatters.locale,
      name: _lease.currency,
    ).currencySymbol;
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) => EndSheetFrame(
        title: 'Renouveler le bail',
        icon: EndIcons.refresh,
        iconColor: KitColors.okDark,
        error: _error,
        busy: widget.viewModel.busy,
        backLabel: 'Annuler',
        onBack: () => Navigator.of(context).pop(),
        mainLabel: 'Renouveler',
        onMain: _submit,
        onClose: () => Navigator.of(context).pop(),
        children: [
          KitFieldGroup(
            children: [
              KitFieldColumn(
                label: 'Durée du nouveau terme',
                required: true,
                child: KitSegments<int>(
                  label: 'Durée du nouveau terme',
                  options: [for (final m in _options) (m, '$m mois')],
                  selected: _months,
                  onSelected: (months) => setState(() => _months = months),
                ),
              ),
              if (currentEnd != null)
                KitFieldPair(
                  leftLabel: 'Début',
                  left: _readOnly(
                    Formatters.dateLong(LeaseEndDates.renewalStart(currentEnd)),
                  ),
                  rightLabel: 'Fin',
                  right: _readOnly(
                    Formatters.dateLong(
                      LeaseEndDates.renewalEnd(currentEnd, _months),
                    ),
                  ),
                ),
              if (_rent != null || _charges != null)
                KitFieldPair(
                  leftLabel: 'Nouveau loyer',
                  leftRequired: true,
                  left: _rent == null
                      ? const SizedBox.shrink()
                      : _amount(_rentField, 'Nouveau loyer', suffix),
                  rightLabel: 'Nouvelles charges',
                  right: _charges == null
                      ? const SizedBox.shrink()
                      : _amount(_chargesField, 'Nouvelles charges', suffix),
                ),
              if (_rent != null)
                KitSwitchRow(
                  title: 'Loyer indexé sur l’IRL',
                  subtitle: 'Révision annuelle à la date anniversaire',
                  value: _indexed,
                  onChanged: (value) => setState(() => _indexed = value),
                ),
            ],
          ),
          KitRegister(
            children: [
              _SumRow(label: 'Total mensuel', value: _total, ok: true),
              _SumRow(label: 'Variation du loyer', value: _delta),
            ],
          ),
        ],
      ),
    );
  }

  Widget _readOnly(String text) => Align(
    alignment: Alignment.centerLeft,
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: KitText.body,
    ),
  );

  Widget _amount(
    TextEditingController controller,
    String label,
    String suffix,
  ) => Row(
    spacing: 4,
    children: [
      Expanded(
        child: Semantics(
          label: label,
          textField: true,
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 ,.]')),
            ],
            onChanged: (_) => setState(() => _error = null),
            style: KitText.body,
            cursorColor: KitColors.accent,
            decoration: const InputDecoration(
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ),
      Text(suffix, style: KitText.sub),
    ],
  );
}

class const _SumRow({
  required final String label,
  required final String value,
  final bool ok = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label : $value',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                height: 20 / 13,
                color: KitColors.muted,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              height: 20 / 13,
              fontWeight: FontWeight.w600,
              color: ok ? KitColors.okDark : KitColors.text,
            ),
          ),
        ],
      ),
    ),
  );
}
