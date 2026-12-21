import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_options.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import '../viewmodels/mandate_form_viewmodel.dart';
import 'form_fields.dart';
import 'mandate_form_parts.dart';
import 'option_picker.dart';
import 'terms_form.dart';

class const MandateFormBody({
  super.key,
  required final MandateFormSetup setup,
  required final MandateFormViewModel viewModel,
  required final SearchOptionsViewModel<PartyOption> parties,
  required final SearchOptionsViewModel<UnitOption> units,
}) extends StatefulWidget {
  @override
  State<MandateFormBody> createState() => _MandateFormBodyState();
}

class _MandateFormBodyState() extends State<MandateFormBody> {
  late final TermsFormController _terms;
  late final bool _draft;
  late final String _currency = widget.setup.currency;
  final _note = TextEditingController();
  final _renewalMonths = TextEditingController(text: '12');
  final _noticeMonths = TextEditingController(text: '3');
  PartyOption? _mandant;
  String? _typeId;
  DateTime? _startsOn;
  DateTime? _endDate;
  bool _tacit = false;
  final List<UnitOption> _units = [];
  Map<String, List<String>> _errors = {};
  String? _message;

  @override
  void initState() {
    super.initState();
    final existing = widget.setup.existing;
    final defaults = widget.setup.defaults;
    _draft = existing == null || existing.summary.status == MandateStatus.draft;
    if (existing != null) {
      final mandate = existing.summary;
      _terms = mandate.terms == null
          ? TermsFormController(currency: _currency)
          : TermsFormController.fromTerms(mandate.terms!, _currency);
      _mandant = PartyOption(
        id: mandate.mandant.id,
        name: mandate.mandant.displayName,
        isCompany: false,
      );
      _typeId = mandate.typeId;
      _startsOn = mandate.startsOn;
      _endDate = mandate.endDate;
      _tacit = mandate.tacitRenewal;
      _renewalMonths.text = '${existing.renewalMonths}';
      _noticeMonths.text = '${existing.noticeMonths}';
      _note.text = existing.note ?? '';
      for (final line in mandate.currentUnits) {
        if (line.unitId case final id?) {
          _units.add(
            UnitOption(
              id: id,
              reference: line.reference ?? '',
              propertyName: line.propertyName ?? '',
            ),
          );
        }
      }
    } else {
      _terms = defaults == null
          ? TermsFormController(currency: _currency)
          : TermsFormController.fromDefaults(defaults);
    }
  }

  @override
  void dispose() {
    _terms.dispose();
    _note.dispose();
    _renewalMonths.dispose();
    _noticeMonths.dispose();
    super.dispose();
  }

  String? _error(List<String> keys) => firstError(_errors, keys);

  Future<void> _pickMandant() async {
    final party = await showOptionPicker<PartyOption>(
      context,
      title: 'Choisir le mandant',
      hint: 'Nom du propriétaire',
      viewModel: widget.parties,
      titleOf: (party) => party.name,
      subtitleOf: (party) => [partyKindText(party), ?party.email].join(' · '),
    );
    if (party != null) setState(() => _mandant = party);
  }

  Future<void> _addUnit() async {
    final unit = await showOptionPicker<UnitOption>(
      context,
      title: 'Ajouter un bien',
      hint: 'Référence du lot ou nom du bien',
      viewModel: widget.units,
      titleOf: (unit) => unit.label,
    );
    if (unit == null || _units.any((u) => u.id == unit.id)) return;
    setState(() => _units.add(unit));
  }

  Map<String, List<String>> _validate() {
    final errors = <String, List<String>>{};
    void add(String key, String message) => errors[key] = [message];
    if (_mandant == null) {
      add('mandant_party_id', 'Choisissez le mandant.');
    }
    if (_typeId == null) {
      add('mandate_type_term_id', 'Choisissez le type de mandat.');
    }
    if (_startsOn == null) add('starts_on', 'Indiquez la date de début.');
    if (_endDate == null) {
      add('end_date', 'Indiquez la date de fin.');
    } else if (_startsOn != null && _endDate!.isBefore(_startsOn!)) {
      add('end_date', 'La fin ne peut pas précéder le début.');
    }
    final renewal = int.tryParse(_renewalMonths.text.trim());
    if (renewal == null || renewal < 1 || renewal > 120) {
      add('renewal_months', 'Durée de renouvellement : 1 à 120 mois.');
    }
    final notice = int.tryParse(_noticeMonths.text.trim());
    if (notice == null || notice < 0 || notice > 24) {
      add('notice_months', 'Préavis : 0 à 24 mois.');
    }
    if (_units.isEmpty) add('units', 'Ajoutez au moins un bien.');
    return errors;
  }

  Future<void> _submit() async {
    final viewModel = widget.viewModel;
    final errors = _validate();
    final terms = _draft ? _terms.validate() : null;
    if (errors.isNotEmpty || (_draft && terms == null)) {
      setState(() {
        _errors = errors;
        _message = 'Corrigez les champs signalés.';
      });
      return;
    }
    final note = _note.text.trim();
    final draft = _draft
        ? NewMandateCommand(
            mandantPartyId: _mandant!.id,
            mandateTypeId: _typeId!,
            startsOn: _startsOn!,
            endDate: _endDate!,
            tacitRenewal: _tacit,
            renewalMonths: int.parse(_renewalMonths.text.trim()),
            noticeMonths: int.parse(_noticeMonths.text.trim()),
            currency: _currency,
            note: note.isEmpty ? null : note,
            terms: terms!,
            units: [for (final unit in _units) UnitInput(unitId: unit.id)],
          )
        : null;
    final result = widget.setup.existing == null
        ? await viewModel.create(draft!)
        : await viewModel.update(
            MandateChanges(
              tacitRenewal: _tacit,
              renewalMonths: int.parse(_renewalMonths.text.trim()),
              note: note.isEmpty ? null : note,
              draft: draft,
            ),
          );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        final id = viewModel.savedId!;
        final nav = Navigator.of(context);
        if (widget.setup.existing == null) {
          await nav.pushReplacementNamed<Object?, Object?>(
            RouteName.agencyMandate,
            arguments: ResourceArgs(id),
          );
        } else {
          nav.pop(true);
        }
      case WriteRefused(:final message, :final fieldErrors):
        _terms.showServerErrors(fieldErrors);
        setState(() {
          _errors = fieldErrors;
          _message = fieldErrors.isEmpty
              ? message
              : 'Corrigez les champs signalés.';
        });
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final setup = widget.setup;
    final busy = widget.viewModel.busy;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (!_draft)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.md),
            child: InlineMessage(
              message: 'Ce mandat est signé : seuls le renouvellement et la note se modifient ici. Les honoraires passent par un avenant, les biens par la fiche.',
              tone: PillTone.info,
            ),
          ),
        if (_message case final message?)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: InlineMessage(message: message),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            if (_draft) ...[
              PickerField(
                label: 'Mandant',
                value: _mandant?.name,
                placeholder: 'Choisir le propriétaire',
                onTap: _pickMandant,
                error: _error(const ['mandant_party_id']),
              ),
              ChoiceField(
                label: 'Type de mandat',
                values: setup.types,
                selected: setup.types.where((t) => t.id == _typeId).firstOrNull,
                labelOf: (type) => type.label,
                onChanged: (type) => setState(() => _typeId = type.id),
                error: _error(const ['mandate_type_term_id']),
              ),
              DateField(
                label: 'Début du mandat',
                value: _startsOn,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100, 12, 31),
                onChanged: (date) => setState(() => _startsOn = date),
                error: _error(const ['starts_on']),
              ),
              DateField(
                label: 'Fin du mandat',
                value: _endDate,
                initialDate: _startsOn?.add(const Duration(days: 365)),
                firstDate: _startsOn ?? DateTime(2000),
                lastDate: DateTime(2200, 12, 31),
                onChanged: (date) => setState(() => _endDate = date),
                error: _error(const ['end_date']),
              ),
              ErrorTextField(
                label: 'Préavis (mois)',
                placeholder: '3',
                controller: _noticeMonths,
                keyboardType: TextInputType.number,
                error: _error(const ['notice_months']),
              ),
              Text(
                'Devise : $_currency',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            ChoiceField<bool>(
              label: 'Renouvellement',
              values: const [true, false],
              selected: _tacit,
              labelOf: (tacit) => tacit ? 'Tacite' : 'Exprès',
              onChanged: (tacit) => setState(() => _tacit = tacit),
              error: _error(const ['tacit_renewal']),
            ),
            ErrorTextField(
              label: 'Durée de renouvellement (mois)',
              placeholder: '12',
              controller: _renewalMonths,
              keyboardType: TextInputType.number,
              error: _error(const ['renewal_months']),
            ),
            if (_draft)
              SelectedUnits(
                units: _units,
                onAdd: _addUnit,
                onRemove: (unit) => setState(() => _units.remove(unit)),
                error: _error(const ['units', 'units.0.unit_id']),
              ),
            if (_draft) TermsFormFields(controller: _terms),
            ErrorTextField(
              label: 'Note interne (facultatif)',
              placeholder: 'Précisions sur le mandat',
              controller: _note,
              maxLines: 3,
              maxLength: 5000,
              error: _error(const ['note']),
            ),
            AppButton(
              label: setup.existing == null
                  ? 'Créer le mandat'
                  : 'Enregistrer les modifications',
              expanded: true,
              loading: busy,
              onPressed: busy ? null : _submit,
            ),
          ],
        ),
      ],
    );
  }
}
