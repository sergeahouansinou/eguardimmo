import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../org_ui/ag_empty.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/irl_settings.dart';
import '../models/settings_data.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/settings_card.dart';
import '../widgets/settings_choice.dart';
import '../widgets/settings_form_page.dart';
import '../widgets/settings_format.dart';
import '../widgets/settings_loader.dart';
import '../widgets/settings_save.dart';

/// Planche 178 : révision annuelle des loyers selon l'indice IRL.
class const IrlScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SettingsLoader(
    title: 'Révision IRL',
    builder: (_, data) => _IrlForm(data: data),
  );
}

class const _IrlForm({required final SettingsData data})
    extends StatefulWidget {
  static const quarters = [
    (1, 'T1 - 1er trimestre'),
    (2, 'T2 - 2e trimestre'),
    (3, 'T3 - 3e trimestre'),
    (4, 'T4 - 4e trimestre'),
  ];
  static const yearMessage = 'Année à 4 chiffres (ex : 2026).';
  static const indexMessage = 'Indice invalide (ex : 145,27).';

  @override
  State<_IrlForm> createState() => _IrlFormState();
}

class _IrlFormState() extends State<_IrlForm> {
  late bool _enabled;
  late bool _notify;
  late int _quarter;
  late final TextEditingController _year;
  late final TextEditingController _index;
  bool _tried = false;
  String? _failure;

  @override
  void initState() {
    super.initState();
    final settings = widget.data.bundle.irl;
    _enabled = settings.enabled;
    _notify = settings.notifyRevisions;
    _quarter = settings.referenceQuarter;
    _year = TextEditingController(text: '${settings.referenceYear ?? ''}');
    _index = TextEditingController(
      text: settings.indexHundredths == null
          ? ''
          : SettingsFormat.index(settings.indexHundredths!),
    );
  }

  @override
  void dispose() {
    _year.dispose();
    _index.dispose();
    super.dispose();
  }

  int? get _yearValue {
    final text = _year.text.trim();
    final year = RegExp(r'^\d{4}$').hasMatch(text) ? int.parse(text) : null;
    return year != null && year >= 2000 && year <= 2100 ? year : null;
  }

  int? get _indexValue => SettingsFormat.parseIndex(_index.text);

  String? get _yearError =>
      _enabled && _tried && _yearValue == null ? _IrlForm.yearMessage : null;

  String? get _indexError =>
      _enabled && _tried && _indexValue == null ? _IrlForm.indexMessage : null;

  Future<void> _save() async {
    setState(() {
      _tried = true;
      _failure = null;
    });
    if (_enabled && (_yearValue == null || _indexValue == null)) return;
    final settings = IrlSettings(
      enabled: _enabled,
      referenceQuarter: _quarter,
      referenceYear: _yearValue,
      indexHundredths: _indexValue,
      notifyRevisions: _notify,
    );
    final viewModel = context.read<SettingsViewModel>();
    final failure = await saveSettings(
      context,
      () => viewModel.saveIrl(settings),
    );
    if (!mounted) return;
    setState(() => _failure = failure);
    if (failure == null) agToast(context, 'Paramètres IRL sauvegardés');
  }

  Widget _input({
    required String label,
    required String placeholder,
    required TextEditingController controller,
    required String? error,
    required List<TextInputFormatter> formatters,
  }) => AgFieldRow(
    label: label,
    required: true,
    error: error,
    child: AgTextInput(
      controller: controller,
      placeholder: placeholder,
      semanticLabel: label,
      invalid: error != null,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      formatters: formatters,
      onChanged: (_) => setState(() {}),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final errors = (_yearError == null ? 0 : 1) + (_indexError == null ? 0 : 1);
    final reference =
        '${_year.text.trim().isEmpty ? 'AAAA' : _year.text.trim()}-T$_quarter';
    return SettingsFormPage(
      title: 'Révision IRL',
      canEdit: widget.data.canEdit,
      busy: context.watch<SettingsViewModel>().busy,
      onSave: _save,
      failure: _failure,
      summary: errors == 0 ? null : SettingsFormat.corrections(errors),
      children: [
        SettingsCard(
          children: [
            AgFieldSet(
              children: [
                AgSwitchRow(
                  label: 'Activer la révision IRL',
                  description: 'Les loyers sont révisés chaque année à la date anniversaire du bail.',
                  value: _enabled,
                  onChanged: (value) => setState(() => _enabled = value),
                ),
              ],
            ),
          ],
        ),
        SettingsCard(
          title: 'Trimestre et année de référence',
          dimmed: !_enabled,
          children: [
            AgFieldSet(
              children: [
                AgFieldRow(
                  label: 'Trimestre',
                  child: SettingsChoiceField<int>(
                    label: 'Trimestre',
                    options: _IrlForm.quarters,
                    selected: _quarter,
                    onSelected: (quarter) => setState(() => _quarter = quarter),
                  ),
                ),
                _input(
                  label: 'Année de référence',
                  placeholder: '2026',
                  controller: _year,
                  error: _yearError,
                  formatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                ),
                _input(
                  label: 'Valeur de l’indice IRL',
                  placeholder: '145,27',
                  controller: _index,
                  error: _indexError,
                  formatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(AgIcons.info, size: 14, color: AgC.ok),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Source : INSEE, publié chaque trimestre (art. 17-1 de la loi de 1989). Référence enregistrée sur les baux : ',
                      children: [
                        TextSpan(
                          text: reference,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                            color: AgC.accentDark,
                          ),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      color: AgC.muted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        SettingsCard(
          dimmed: !_enabled,
          children: [
            AgFieldSet(
              children: [
                AgSwitchRow(
                  label: 'Notifier automatiquement les révisions',
                  description: 'Le locataire et le propriétaire sont prévenus à chaque révision.',
                  value: _notify,
                  onChanged: (value) => setState(() => _notify = value),
                ),
              ],
            ),
          ],
        ),
        const AgSection(title: 'Prochaines révisions'),
        Opacity(
          opacity: _enabled ? 1 : .4,
          child: const AgEmpty(
            title: 'Aucune révision à afficher',
            message:
                'Le calendrier des révisions n’est pas fourni par le serveur.',
          ),
        ),
      ],
    );
  }
}
