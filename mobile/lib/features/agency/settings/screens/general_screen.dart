import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_style.dart';
import '../models/general_settings.dart';
import '../models/settings_data.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/general_fields.dart';
import '../widgets/settings_card.dart';
import '../widgets/settings_choice.dart';
import '../widgets/settings_form_page.dart';
import '../widgets/settings_format.dart';
import '../widgets/settings_icons.dart';
import '../widgets/settings_loader.dart';
import '../widgets/settings_save.dart';
import '../widgets/upper_case_formatter.dart';

/// Planche 174 : monnaie, langue, fuseau, identité légale, carte
/// professionnelle et coordonnées bancaires de l'agence.
class const GeneralScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SettingsLoader(
    title: 'Général',
    builder: (_, data) => _GeneralForm(data: data),
  );
}

class const _GeneralForm({required final SettingsData data})
    extends StatefulWidget {
  @override
  State<_GeneralForm> createState() => _GeneralFormState();
}

class _GeneralFormState() extends State<_GeneralForm> {
  late final Map<String, TextEditingController> _controllers;
  late DocumentLanguage _language;
  late String _timezone;
  bool _tried = false;
  String? _failure;

  String get _currency => widget.data.organization.currency;

  @override
  void initState() {
    super.initState();
    final data = widget.data;
    final initial = GeneralFields.initial(
      data.legalIdentity,
      data.bundle.general,
      data.organization,
    );
    _controllers = {
      for (final entry in initial.entries)
        entry.key: TextEditingController(text: entry.value),
    };
    _language = data.bundle.general.documentLanguage;
    _timezone = data.organization.timezone;
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<String, String> get _values => {
    for (final entry in _controllers.entries) entry.key: entry.value.text,
  };

  String? _error(String key) => _tried
      ? GeneralFields.error(
          key,
          _controllers[key]?.text ?? '',
          currency: _currency,
        )
      : null;

  int get _errorCount => [
    for (final group in GeneralFields.groups)
      for (final field in group.fields)
        if (_error(field.key) != null) field,
  ].length;

  Future<void> _save() async {
    setState(() {
      _tried = true;
      _failure = null;
    });
    final values = _values;
    final invalid = GeneralFields.groups.any(
      (group) => group.fields.any(
        (field) =>
            GeneralFields.error(
              field.key,
              values[field.key] ?? '',
              currency: _currency,
            ) !=
            null,
      ),
    );
    if (invalid) return;
    final data = widget.data;
    final identity = GeneralFields.identity(
      values,
      data.legalIdentity,
      data.organization,
    );
    final identityChanged =
        data.legalIdentity == null ||
        jsonEncode(identity.toJson()) !=
            jsonEncode(data.legalIdentity!.toJson());
    final settings = GeneralSettings(
      documentLanguage: _language,
      bankHolder: GeneralFields.clean(values['ti'] ?? ''),
      iban: GeneralFields.clean(
        GeneralFields.compactIban(values['iban'] ?? ''),
      ),
      bic: GeneralFields.clean(values['bic'] ?? ''),
    );
    final viewModel = context.read<SettingsViewModel>();
    final failure = await saveSettings(
      context,
      () => viewModel.saveGeneral(
        settings: settings,
        identity: identityChanged ? identity : null,
        timezone: _timezone == data.organization.timezone ? null : _timezone,
      ),
    );
    if (!mounted) return;
    setState(() => _failure = failure);
    if (failure == null) agToast(context, 'Paramètres généraux sauvegardés');
  }

  Widget _field(GeneralField field) {
    final error = _error(field.key);
    final label = field.amount
        ? '${field.label} (${SettingsCurrency.symbol(_currency)})'
        : field.label;
    return AgFieldRow(
      label: label,
      required: field.required,
      error: error,
      child: AgTextInput(
        controller: _controllers[field.key]!,
        placeholder: field.placeholder,
        semanticLabel: label,
        invalid: error != null,
        keyboardType: field.digits
            ? TextInputType.number
            : field.amount
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        capitalization: field.upper
            ? TextCapitalization.characters
            : TextCapitalization.none,
        formatters: [
          if (field.digits) FilteringTextInputFormatter.digitsOnly,
          if (field.amount)
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          if (field.upper) const UpperCaseFormatter(),
        ],
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const groups = GeneralFields.groups;
    final count = _errorCount;
    return SettingsFormPage(
      title: 'Général',
      canEdit: widget.data.canEdit,
      busy: context.watch<SettingsViewModel>().busy,
      onSave: _save,
      failure: _failure,
      summary: count == 0 ? null : SettingsFormat.corrections(count),
      children: [
        SettingsCard(
          title: 'Monnaie, langue et fuseau',
          children: [
            AgFieldSet(
              children: [
                AgFieldRow(
                  label: 'Devise',
                  child: _CurrencyValue(currency: _currency),
                ),
                AgFieldRow(
                  label: 'Langue des documents',
                  stacked: true,
                  child: AgSegments<DocumentLanguage>(
                    options: [
                      for (final language in DocumentLanguage.values)
                        (language, language.label),
                    ],
                    selected: _language,
                    onSelected: (language) =>
                        setState(() => _language = language),
                    semanticLabel: 'Langue des documents',
                  ),
                ),
                AgFieldRow(
                  label: 'Fuseau horaire',
                  child: SettingsChoiceField<String>(
                    label: 'Fuseau horaire',
                    options: GeneralFields.timezoneOptions(
                      widget.data.organization.timezone,
                    ),
                    selected: _timezone,
                    onSelected: (zone) => setState(() => _timezone = zone),
                  ),
                ),
              ],
            ),
          ],
        ),
        for (var i = 0; i < groups.length; i++)
          SettingsCard(
            title: groups[i].title,
            ruled: i < groups.length - 1,
            children: [
              AgFieldSet(
                children: [for (final f in groups[i].fields) _field(f)],
              ),
            ],
          ),
      ],
    );
  }
}

class const _CurrencyValue({required final String currency})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Devise : ${SettingsCurrency.name(currency)}, pays de l’agence',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          spacing: 8,
          children: [
            const Icon(SettingsIcons.deposit, size: 16, color: AgC.text2),
            Expanded(
              child: Text(
                SettingsCurrency.name(currency),
                style: const TextStyle(fontSize: 14, color: AgC.text2),
              ),
            ),
            const Flexible(
              child: Text(
                'Pays de l’agence',
                style: AgText.tiny,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
