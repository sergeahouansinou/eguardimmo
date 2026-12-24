import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../org_ui/ag_chips.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../../organization/models/legal_identity.dart';
import '../models/billing_settings.dart';
import '../models/settings_data.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/settings_card.dart';
import '../widgets/settings_form_page.dart';
import '../widgets/settings_icons.dart';
import '../widgets/settings_loader.dart';
import '../widgets/settings_save.dart';
import '../widgets/settings_stepper.dart';

/// Planche 175 : références des documents, délais de paiement, taux de retard,
/// TVA des honoraires, envoi automatique des quittances.
class const BillingScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SettingsLoader(
    title: 'Quittances & baux',
    builder: (_, data) => _BillingForm(data: data),
  );
}

class const _BillingForm({required final SettingsData data})
    extends StatefulWidget {
  static const defaultTerm = 30;
  static const termRange = (min: 0, max: 120);
  static const references = [
    ('Quittance', 'QT-AAAA-NNNN'),
    ('Avis d’échéance', 'AV-AAAA-NNNN'),
    ('Facture', 'FA-AAAA-NNNN'),
    ('Avoir', 'AF-AAAA-NNNN'),
  ];

  @override
  State<_BillingForm> createState() => _BillingFormState();
}

class _BillingFormState() extends State<_BillingForm> {
  late int _pay;
  late int _grace;
  late int _rate;
  late bool _auto;
  late VatRegime _regime;
  late bool _onDebits;
  late int _term;
  String? _failure;

  @override
  void initState() {
    super.initState();
    final settings = widget.data.bundle.billing;
    final identity = widget.data.legalIdentity;
    _pay = settings.paymentDays;
    _grace = settings.graceDays;
    _rate = settings.lateRateBasisPoints;
    _auto = settings.autoSendReceipts;
    _regime = identity?.vatRegime ?? VatRegime.normal;
    _onDebits = identity?.vatOnDebits ?? false;
    _term = identity?.paymentTermsDays ?? _BillingForm.defaultTerm;
  }

  Future<void> _save() async {
    setState(() => _failure = null);
    final identity = widget.data.legalIdentity;
    final taxed =
        identity == null ||
            (identity.vatRegime == _regime &&
                identity.vatOnDebits == _onDebits &&
                identity.paymentTermsDays == _term)
        ? null
        : identity.withTax(
            vatNumber: identity.vatNumber,
            vatRegime: _regime,
            vatOnDebits: _onDebits,
            paymentTermsDays: _term,
          );
    final settings = BillingSettings(
      paymentDays: _pay,
      graceDays: _grace,
      lateRateBasisPoints: _rate,
      autoSendReceipts: _auto,
    );
    final viewModel = context.read<SettingsViewModel>();
    final failure = await saveSettings(
      context,
      () => viewModel.saveBilling(settings: settings, identity: taxed),
    );
    if (!mounted) return;
    setState(() => _failure = failure);
    if (failure == null) agToast(context, 'Paramètres quittances sauvegardés');
  }

  @override
  Widget build(BuildContext context) {
    final year = context.read<AppClock>().now().year;
    final hasIdentity = widget.data.legalIdentity != null;
    return SettingsFormPage(
      title: 'Quittances & baux',
      canEdit: widget.data.canEdit,
      busy: context.watch<SettingsViewModel>().busy,
      onSave: _save,
      failure: _failure,
      children: [
        SettingsCard(
          title: 'Références des documents',
          gap: 8,
          children: [
            const Text(
              'Numérotation continue, par type et par année. Le format est verrouillé : des références ont déjà été générées.',
              style: AgText.caption,
            ),
            for (final (label, format) in _BillingForm.references)
              _ReferenceRow(label: label, format: format),
            Text(
              'Aperçu de la prochaine quittance : QT-$year-NNNN',
              style: AgText.tiny,
            ),
          ],
        ),
        SettingsCard(
          title: 'Délais de paiement',
          gap: 12,
          children: [
            SettingsStepperRow(
              label: 'Jours pour payer',
              description: 'Délai accordé au locataire pour régler le loyer.',
              stepper: SettingsStepper(
                label: 'Jours pour payer',
                value: _pay,
                min: BillingSettings.paymentDaysRange.min,
                max: BillingSettings.paymentDaysRange.max,
                onChanged: (value) => setState(() => _pay = value),
              ),
            ),
            SettingsStepperRow(
              label: 'Jours de grâce',
              description:
                  'Délai supplémentaire avant de déclencher la relance.',
              stepper: SettingsStepper(
                label: 'Jours de grâce',
                value: _grace,
                min: BillingSettings.graceDaysRange.min,
                max: BillingSettings.graceDaysRange.max,
                onChanged: (value) => setState(() => _grace = value),
              ),
            ),
          ],
        ),
        SettingsCard(
          title: 'Taux de retard',
          gap: 8,
          children: [
            const Text(
              'Appliqué aux loyers non réglés dans les délais.',
              style: AgText.caption,
            ),
            AgChipWrap(
              chips: [
                for (final rate in BillingSettings.lateRates)
                  AgChip(
                    label: '${rate ~/ 100} %',
                    selected: _rate == rate,
                    onTap: () => setState(() => _rate = rate),
                  ),
              ],
            ),
          ],
        ),
        if (!hasIdentity)
          const AgNote(
            text: 'Renseignez d’abord l’identité légale dans « Général » pour définir le régime de TVA et le délai de règlement des honoraires.',
          ),
        SettingsCard(
          title: 'Factures d’honoraires',
          gap: 12,
          dimmed: !hasIdentity,
          children: [
            AgFieldSet(
              children: [
                AgFieldRow(
                  label: 'Régime de TVA',
                  stacked: true,
                  child: AgSegments<VatRegime>(
                    options: [
                      for (final regime in VatRegime.values)
                        (regime, regime.label),
                    ],
                    selected: _regime,
                    onSelected: (regime) => setState(() => _regime = regime),
                    semanticLabel: 'Régime de TVA',
                  ),
                ),
                AgSwitchRow(
                  label: 'TVA sur les débits',
                  description: 'Exigible dès la facture émise.',
                  value: _onDebits,
                  onChanged: (value) => setState(() => _onDebits = value),
                ),
              ],
            ),
            SettingsStepperRow(
              label: 'Délai de règlement',
              description: '0 à 120 jours après émission.',
              stepper: SettingsStepper(
                label: 'Délai de règlement',
                value: _term,
                min: _BillingForm.termRange.min,
                max: _BillingForm.termRange.max,
                step: 5,
                onChanged: (value) => setState(() => _term = value),
              ),
            ),
          ],
        ),
        SettingsCard(
          title: 'Envoi automatique',
          ruled: false,
          children: [
            AgFieldSet(
              children: [
                AgSwitchRow(
                  label: 'Envoyer les quittances automatiquement',
                  description: 'Le locataire reçoit la quittance par e-mail dès sa génération.',
                  value: _auto,
                  onChanged: (value) => setState(() => _auto = value),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class const _ReferenceRow({
  required final String label,
  required final String format,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label : $format, format verrouillé',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AgC.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AgC.box),
        ),
        child: Row(
          spacing: 8,
          children: [
            const Icon(SettingsIcons.deposit, size: 15, color: AgC.text2),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, color: AgC.text2),
              ),
            ),
            Flexible(
              child: Text(
                format,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                  color: AgC.accentDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
