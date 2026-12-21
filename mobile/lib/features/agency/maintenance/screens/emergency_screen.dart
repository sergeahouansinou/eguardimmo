import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/amount_input.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/emergency_draft.dart';
import '../models/form_references.dart';
import '../viewmodels/emergency_form_viewmodel.dart';
import '../viewmodels/emergency_viewmodel.dart';
import '../widgets/emergency_progress.dart';
import '../widgets/unit_field.dart';
import '../widgets/unit_picker_sheet.dart';

class const EmergencyScreen({super.key, required final String organization})
    extends StatefulWidget {
  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState() extends State<EmergencyScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _room = TextEditingController();
  final _reason = TextEditingController();
  final _amount = TextEditingController();
  UnitOption? _unit;
  NatureTerm? _nature;
  EmergencySupplier? _supplier;
  bool _commonArea = false;
  String? _unitError;
  String? _natureError;
  EmergencyDraft? _draft;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _room.dispose();
    _reason.dispose();
    _amount.dispose();
    super.dispose();
  }

  String? _length(String? value, String label, int min, int max) {
    final text = (value ?? '').trim();
    if (text.length < min) return '$label : $min caractères minimum.';
    if (text.length > max) return '$label : $max caractères maximum.';
    return null;
  }

  Future<void> _pickUnit(EmergencyFormViewModel form) async {
    final picked = await showUnitPicker(
      context,
      organization: widget.organization,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _unit = picked;
      _unitError = null;
    });
    await form.selectUnit(picked.id);
  }

  Future<void> _submit(EmergencyFormViewModel form, String currency) async {
    final valid = _form.currentState!.validate();
    final unit = _unit;
    final nature = _nature;
    final context = form.context;
    setState(() {
      _unitError = unit == null ? 'Choisissez le lot concerné.' : null;
      _natureError = nature == null
          ? 'Choisissez la nature de l’urgence.'
          : null;
      if (unit != null &&
          _commonArea &&
          context?.leaseId == null &&
          context?.mandateId == null) {
        _unitError = 'Ce lot n’a ni bail ni mandat actif : impossible de viser les parties communes.';
      }
    });
    if (!valid || unit == null || nature == null || _unitError != null) return;
    final amountText = _amount.text.trim();
    final estimate = amountText.isEmpty
        ? null
        : AmountInput.parseMinor(amountText, currency);
    final draft = EmergencyDraft(
      natureTermId: nature.id,
      title: _title.text.trim(),
      description: _description.text.trim(),
      reason: _reason.text.trim(),
      unitId: unit.id,
      leaseId: _commonArea ? context?.leaseId : null,
      mandateId: _commonArea ? context?.mandateId : null,
      commonArea: _commonArea,
      room: _room.text.trim(),
      estimatedAmount: estimate,
      supplier: _supplier,
    );
    setState(() => _draft = draft);
    await this.context.read<EmergencyViewModel>().run(draft);
  }

  void _open(String id, int tab) =>
      Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.agencyIntervention,
        arguments: ResourceArgs(id, tab: tab),
      );

  @override
  Widget build(BuildContext context) {
    final run = context.watch<EmergencyViewModel>();
    final form = context.watch<EmergencyFormViewModel>();
    final draft = _draft;
    return SubPageScaffold(
      title: 'Urgence',
      fallbackRoute: RouteName.agencyInterventions,
      body: draft != null && run.started
          ? EmergencyProgress(
              model: run,
              draft: draft,
              onOpen: () => _open(run.interventionId!, 0),
              onBack: () => setState(() => _draft = null),
            )
          : AsyncBody<EmergencyReferences>(
              state: form.state,
              onRetry: form.load,
              builder: (context, references) =>
                  _buildForm(context, form, references),
            ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    EmergencyFormViewModel form,
    EmergencyReferences references,
  ) {
    final theme = Theme.of(context);
    return Form(
      key: _form,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const InlineMessage(
              message:
                  'Engage les travaux sans attendre l’accord du propriétaire. '
                  'À réserver aux dégâts qui ne peuvent pas attendre : fuite, '
                  'panne de sécurité, danger.',
              tone: PillTone.warning,
            ),
            const SizedBox(height: AppSpacing.md),
            UnitField(
              unit: _unit,
              context: form.context,
              loading: form.contextLoading,
              failure: form.contextFailure,
              error: _unitError,
              onPick: () => _pickUnit(form),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _commonArea,
              title: const Text('Parties communes de l’immeuble'),
              onChanged: (value) => setState(() => _commonArea = value),
            ),
            Text('Nature', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            ChoiceWrap(
              children: [
                for (final nature in references.natures)
                  AppChoiceChip(
                    label: nature.label,
                    selected: nature == _nature,
                    onSelected: () => setState(() {
                      _nature = nature;
                      _natureError = null;
                    }),
                  ),
              ],
            ),
            if (_natureError case final message?)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Titre',
              placeholder: 'Ex. : Dégât des eaux dans la cage d’escalier',
              controller: _title,
              maxLength: 120,
              validator: (v) => _length(v, 'Titre', 3, 120),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Description',
              placeholder: 'Ex. : l’eau traverse le plafond du 2e étage',
              controller: _description,
              maxLines: 3,
              maxLength: 1000,
              validator: (v) => _length(v, 'Description', 3, 1000),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Motif de l’urgence',
              placeholder: 'Ex. : risque de court-circuit, coupure impossible',
              controller: _reason,
              maxLines: 2,
              maxLength: 500,
              validator: (v) => _length(v, 'Motif', 3, 500),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Pièce (facultatif)',
              placeholder: 'Ex. : cage d’escalier',
              controller: _room,
              maxLength: 80,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Estimation en ${references.currency} (facultatif)',
              placeholder: 'Ex. : 450',
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) return null;
                return AmountInput.parseMinor(text, references.currency) == null
                    ? 'Montant invalide pour la devise ${references.currency}.'
                    : null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Prestataire à mobiliser', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            ChoiceWrap(
              children: [
                AppChoiceChip(
                  label: 'Aucun pour l’instant',
                  selected: _supplier == null,
                  onSelected: () => setState(() => _supplier = null),
                ),
                for (final supplier in references.suppliers)
                  AppChoiceChip(
                    label: supplier.name,
                    selected: _supplier == supplier,
                    onSelected: () => setState(() => _supplier = supplier),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Engager l’urgence',
              style: AppButtonStyle.danger,
              expanded: true,
              onPressed: () => _submit(form, references.currency),
            ),
          ],
        ),
      ),
    );
  }
}
