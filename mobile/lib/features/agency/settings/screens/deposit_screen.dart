import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_icon_chip.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_style.dart';
import '../models/deposit_settings.dart';
import '../models/settings_data.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/settings_card.dart';
import '../widgets/settings_form_page.dart';
import '../widgets/settings_format.dart';
import '../widgets/settings_hint.dart';
import '../widgets/settings_icons.dart';
import '../widgets/settings_loader.dart';
import '../widgets/settings_save.dart';

/// Planche 177 : plafond légal, délais de restitution et pénalité de retard du
/// dépôt de garantie, avec un exemple chiffré.
class const DepositScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SettingsLoader(
    title: 'Dépôt de garantie',
    builder: (_, data) => _DepositForm(data: data),
  );
}

class const _DepositForm({required final SettingsData data})
    extends StatefulWidget {
  static const sampleRent = 850;
  static const requiredMessage = 'Champ requis';

  @override
  State<_DepositForm> createState() => _DepositFormState();
}

class _DepositFormState() extends State<_DepositForm> {
  late int _cap;
  late final TextEditingController _compliant;
  late final TextEditingController _damaged;
  late final TextEditingController _rate;
  bool _tried = false;
  String? _failure;

  @override
  void initState() {
    super.initState();
    final settings = widget.data.bundle.deposit;
    _cap = settings.capMonths;
    _compliant = TextEditingController(text: '${settings.returnDaysCompliant}');
    _damaged = TextEditingController(text: '${settings.returnDaysDamaged}');
    _rate = TextEditingController(
      text: SettingsFormat.rate(settings.latePenaltyBasisPoints),
    );
  }

  @override
  void dispose() {
    _compliant.dispose();
    _damaged.dispose();
    _rate.dispose();
    super.dispose();
  }

  static int? _days(String text) {
    final days = int.tryParse(text.trim());
    return days != null &&
            days > 0 &&
            RegExp(r'^\d{1,3}$').hasMatch(text.trim())
        ? days
        : null;
  }

  int? get _rateBasisPoints => SettingsFormat.parseRate(_rate.text);

  bool get _valid =>
      _days(_compliant.text) != null &&
      _days(_damaged.text) != null &&
      _rateBasisPoints != null;

  String? _error(bool valid) =>
      _tried && !valid ? _DepositForm.requiredMessage : null;

  Future<void> _save() async {
    setState(() {
      _tried = true;
      _failure = null;
    });
    if (!_valid) return;
    final settings = DepositSettings(
      capMonths: _cap,
      returnDaysCompliant: _days(_compliant.text)!,
      returnDaysDamaged: _days(_damaged.text)!,
      latePenaltyBasisPoints: _rateBasisPoints!,
    );
    final viewModel = context.read<SettingsViewModel>();
    final failure = await saveSettings(
      context,
      () => viewModel.saveDeposit(settings),
    );
    if (!mounted) return;
    setState(() => _failure = failure);
    if (failure == null) {
      agToast(context, 'Paramètres dépôt de garantie sauvegardés');
    }
  }

  AgFieldRow _field(
    String label,
    String placeholder,
    TextEditingController controller,
    bool valid, {
    required List<TextInputFormatter> formatters,
    required int maxLength,
  }) {
    final error = _error(valid);
    return AgFieldRow(
      label: label,
      required: true,
      error: error,
      child: AgTextInput(
        controller: controller,
        placeholder: placeholder,
        semanticLabel: label,
        invalid: error != null,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        maxLength: maxLength,
        formatters: formatters,
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = widget.data.organization.currency;
    final rent =
        _DepositForm.sampleRent * _pow10(Formatters.decimalsFor(currency));
    final penalty = (rent * (_rateBasisPoints ?? 0) + 5000) ~/ 10000;
    final invalid = [
      _days(_compliant.text),
      _days(_damaged.text),
      _rateBasisPoints,
    ].where((value) => value == null).length;
    return SettingsFormPage(
      title: 'Dépôt de garantie',
      canEdit: widget.data.canEdit,
      busy: context.watch<SettingsViewModel>().busy,
      onSave: _save,
      failure: _failure,
      summary: _tried && invalid > 0
          ? SettingsFormat.corrections(invalid)
          : null,
      children: [
        SettingsCard(
          title: 'Plafond légal',
          children: [
            AgSegments<int>(
              options: const [
                (1, '1 mois (bail nu)'),
                (2, '2 mois (bail meublé)'),
              ],
              selected: _cap,
              onSelected: (months) => setState(() => _cap = months),
              semanticLabel: 'Plafond légal',
            ),
            const SettingsHint(
              text: 'Le plafond s’applique à la création du bail, selon son régime (nu, meublé).',
            ),
          ],
        ),
        SettingsCard(
          title: 'Délais de restitution',
          children: [
            AgFieldSet(
              children: [
                _field(
                  'Jours (logement en bon état)',
                  '30',
                  _compliant,
                  _days(_compliant.text) != null,
                  formatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 3,
                ),
                _field(
                  'Jours (dégradations constatées)',
                  '60',
                  _damaged,
                  _days(_damaged.text) != null,
                  formatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 3,
                ),
                _field(
                  '% par mois de retard',
                  '10,0',
                  _rate,
                  _rateBasisPoints != null,
                  formatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  maxLength: 4,
                ),
              ],
            ),
            const SettingsHint(
              text: 'Un mois si l’état des lieux est conforme, deux mois en cas de dégradations constatées.',
            ),
          ],
        ),
        SettingsCard(
          title:
              'Exemple pour un loyer de ${Formatters.money(rent, currency: currency)}',
          ruled: false,
          gap: 8,
          children: [
            Row(
              spacing: 12,
              children: [
                const AgIconChip(icon: SettingsIcons.deposit),
                Expanded(
                  child: _Amount(
                    label: 'Dépôt maximal',
                    value: Formatters.money(rent * _cap, currency: currency),
                  ),
                ),
                const AgIconChip(
                  icon: SettingsIcons.penalty,
                  tone: AgTone.warn,
                ),
                Expanded(
                  child: _Amount(
                    label: 'Pénalité par mois',
                    value: Formatters.money(penalty, currency: currency),
                    color: AgC.warn,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static int _pow10(int exponent) {
    var value = 1;
    for (var i = 0; i < exponent; i++) {
      value *= 10;
    }
    return value;
  }
}

class const _Amount({
  required final String label,
  required final String value,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? AgC.text;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AgText.caption),
      Text(value, style: AgText.amount.copyWith(color: color)),
    ],
  );
}
