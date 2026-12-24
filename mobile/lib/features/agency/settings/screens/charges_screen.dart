import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../org_ui/ag_chips.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_style.dart';
import '../models/charges_settings.dart';
import '../models/settings_data.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/settings_card.dart';
import '../widgets/settings_choice.dart';
import '../widgets/settings_form_page.dart';
import '../widgets/settings_hint.dart';
import '../widgets/settings_loader.dart';
import '../widgets/settings_radio.dart';
import '../widgets/settings_save.dart';

/// Planche 176 : provision, régularisation annuelle, clé de répartition et
/// règlement du solde des charges.
class const ChargesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SettingsLoader(
    title: 'Charges',
    builder: (_, data) => _ChargesForm(data: data),
  );
}

class const _ChargesForm({required final SettingsData data})
    extends StatefulWidget {
  @override
  State<_ChargesForm> createState() => _ChargesFormState();
}

class _ChargesFormState() extends State<_ChargesForm> {
  late ProvisionMode _mode;
  late bool _regularization;
  late int _month;
  late AllocationKey _key;
  late BalanceSettlement _settlement;
  String? _failure;

  @override
  void initState() {
    super.initState();
    final settings = widget.data.bundle.charges;
    _mode = settings.provisionMode;
    _regularization = settings.regularizationEnabled;
    _month = settings.regularizationMonth;
    _key = settings.allocationKey;
    _settlement = settings.settlement;
  }

  Future<void> _save() async {
    setState(() => _failure = null);
    final settings = ChargesSettings(
      provisionMode: _mode,
      regularizationEnabled: _regularization,
      regularizationMonth: _month,
      allocationKey: _key,
      settlement: _settlement,
    );
    final viewModel = context.read<SettingsViewModel>();
    final failure = await saveSettings(
      context,
      () => viewModel.saveCharges(settings),
    );
    if (!mounted) return;
    setState(() => _failure = failure);
    if (failure == null) agToast(context, 'Paramètres charges sauvegardés');
  }

  @override
  Widget build(BuildContext context) {
    return SettingsFormPage(
      title: 'Charges',
      canEdit: widget.data.canEdit,
      busy: context.watch<SettingsViewModel>().busy,
      onSave: _save,
      failure: _failure,
      children: [
        SettingsCard(
          title: 'Mode de provision',
          children: [
            AgSegments<ProvisionMode>(
              options: [
                for (final mode in ProvisionMode.values) (mode, mode.label),
              ],
              selected: _mode,
              onSelected: (mode) => setState(() => _mode = mode),
              semanticLabel: 'Mode de provision',
            ),
            SettingsHint(text: _mode.hint),
          ],
        ),
        SettingsCard(
          title: 'Régularisation annuelle',
          gap: 12,
          children: [
            AgFieldSet(
              children: [
                AgSwitchRow(
                  label: 'Régularisation des charges',
                  description: 'Compare les provisions aux dépenses réelles de l’exercice.',
                  value: _regularization,
                  onChanged: (value) => setState(() => _regularization = value),
                ),
              ],
            ),
            if (_regularization) ...[
              AgFieldSet(
                children: [
                  AgFieldRow(
                    label: 'Mois de régularisation',
                    child: SettingsChoiceField<int>(
                      label: 'Mois de régularisation',
                      options: [
                        for (
                          var i = 0;
                          i < ChargesSettings.monthNames.length;
                          i++
                        )
                          (
                            i + 1,
                            '${ChargesSettings.monthNames[i]} (${i + 1})',
                          ),
                      ],
                      selected: _month,
                      onSelected: (month) => setState(() => _month = month),
                    ),
                  ),
                ],
              ),
              const SettingsHint(
                text: 'Une alerte de régularisation est envoyée à l’équipe avant l’échéance.',
                icon: AgIcons.bell,
                iconColor: AgC.warn,
              ),
            ],
          ],
        ),
        SettingsCard(
          title: 'Clé de répartition par défaut',
          gap: 8,
          dimmed: !_regularization,
          children: [
            AgChipWrap(
              chips: [
                for (final key in AllocationKey.values)
                  AgChip(
                    label: key.label,
                    selected: _key == key,
                    onTap: () => setState(() => _key = key),
                  ),
              ],
            ),
          ],
        ),
        SettingsCard(
          title: 'Règlement du solde',
          gap: 2,
          ruled: false,
          dimmed: !_regularization,
          children: [
            for (final settlement in BalanceSettlement.values)
              SettingsRadioRow(
                label: settlement.label,
                description: settlement.description,
                selected: _settlement == settlement,
                onTap: () => setState(() => _settlement = settlement),
              ),
          ],
        ),
      ],
    );
  }
}
