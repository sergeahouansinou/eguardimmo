import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/state/load_state.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_fields.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_format.dart';
import '../models/mandate_options.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import '../viewmodels/mandate_form_viewmodel.dart';
import 'mandate_picker.dart';
import 'sheet_parts.dart';

const _durations = [12, 24, 36];
const _ownersWithSearch = 6;

/// « Nouveau mandat de gestion » : crée un brouillon ; renvoie sa référence.
Future<String?> showNewMandateSheet(
  BuildContext context, {
  required MandateFormViewModel form,
  required SearchOptionsViewModel<PartyOption> owners,
  required SearchOptionsViewModel<UnitOption> units,
}) => showKitSheet<String>(
  context,
  maxHeightFactor: .92,
  builder: (_) => NewMandateSheet(form: form, owners: owners, units: units),
);

class const NewMandateSheet({
  super.key,
  required final MandateFormViewModel form,
  required final SearchOptionsViewModel<PartyOption> owners,
  required final SearchOptionsViewModel<UnitOption> units,
}) extends StatefulWidget {
  @override
  State<NewMandateSheet> createState() => _NewMandateSheetState();
}

class _NewMandateSheetState() extends State<NewMandateSheet> {
  final _commission = TextEditingController(text: '7');
  final _ownerQuery = TextEditingController();
  PartyOption? _owner;
  UnitOption? _unit;
  DateTime? _start = mandateToday();
  int _duration = 12;
  String? _error;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    unawaited(Future.microtask(() => widget.owners.search('')));
  }

  @override
  void dispose() {
    _commission.dispose();
    _ownerQuery.dispose();
    super.dispose();
  }

  int? get _bps {
    final value = BasisPoints.parse(_commission.text);
    return value != null && value > 0 && value <= 2000 ? value : null;
  }

  MandateTypeOption? _type(List<MandateTypeOption> types) {
    for (final type in types) {
      if (type.label.toLowerCase().contains('gestion')) return type;
    }
    return types.isEmpty ? null : types.first;
  }

  Future<void> _submit() async {
    final setup = widget.form.state.dataOrNull;
    final owner = _owner;
    final unit = _unit;
    final start = _start;
    final bps = _bps;
    setState(() => _submitted = true);
    if (setup == null) return;
    if (bps == null) {
      setState(
        () => _error = 'La commission doit être comprise entre 0 % et 20 %.',
      );
      return;
    }
    if (start == null) {
      setState(() => _error = 'Indiquez la date de début.');
      return;
    }
    if (owner == null) {
      setState(() => _error = 'Choisissez le propriétaire (mandant).');
      return;
    }
    if (unit == null) {
      setState(() => _error = 'Choisissez le premier logement du mandat.');
      return;
    }
    final defaults = setup.defaults;
    final type = _type(setup.types);
    if (defaults == null || type == null) {
      setState(
        () => _error = 'Les honoraires par défaut de l’agence ou le type de mandat ne sont pas définis.',
      );
      return;
    }
    final end = addMonthsClamped(
      start,
      _duration,
    ).subtract(const Duration(days: 1));
    final command = NewMandateCommand(
      mandantPartyId: owner.id,
      mandateTypeId: type.id,
      startsOn: start,
      endDate: DateTime(end.year, end.month, end.day),
      tacitRenewal: false,
      renewalMonths: 12,
      noticeMonths: 3,
      currency: setup.currency,
      note: null,
      terms: TermsInput(
        feeKind: FeeKind.percentage,
        feeBasisPoints: bps,
        feeFlatMinor: null,
        payoutDay: defaults.payoutDay,
        worksLimitMinor: defaults.worksLimit.minor,
        feeBase: defaults.feeBase,
        feeMinimumMinor: defaults.feeMinimum.minor,
        taxMode: defaults.taxMode,
        lettingFeeBasisPoints: defaults.lettingFeeBasisPoints,
        worksFeeBasisPoints: defaults.worksFeeBasisPoints,
      ),
      units: [UnitInput(unitId: unit.id)],
    );
    final result = await widget.form.create(command);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(widget.form.savedReference ?? '');
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.form, widget.owners]),
    builder: (context, _) {
      final setup = widget.form.state;
      final loaded = setup.dataOrNull;
      final busy = widget.form.busy;
      final missingDefaults = loaded != null && loaded.defaults == null;
      return MandateSheet(
        title: 'Nouveau mandat de gestion',
        confirmLabel: 'Créer le mandat',
        busy: busy,
        onConfirm: loaded == null || missingDefaults ? null : _submit,
        cancelLabel: 'Annuler',
        children: [
          if (setup is Failed<MandateFormSetup> && loaded == null)
            _Retry(message: setup.message, onRetry: widget.form.load)
          else if (missingDefaults)
            _MissingDefaults(
              onOpen: () {
                Navigator.of(context).pop();
                Navigator.of(context)
                    .pushNamed<Object?>(RouteName.agencyMandateTerms);
              },
            )
          else
            KitFieldGroup(
              children: [
                KitFieldColumn(
                  label: 'Propriétaire (mandant)',
                  required: true,
                  child: _Owners(
                    state: widget.owners.state,
                    selected: _owner,
                    query: _ownerQuery,
                    onQuery: widget.owners.search,
                    onRetry: widget.owners.load,
                    onPick: (owner) => setState(() => _owner = owner),
                  ),
                ),
                KitFieldRow(
                  label: 'Logement',
                  required: true,
                  child: KitPickField(
                    value: _unit?.label,
                    placeholder: 'Choisir un logement',
                    invalid: _submitted && _unit == null,
                    semanticLabel: 'Logement',
                    onTap: () async {
                      final unit = await showMandatePicker<UnitOption>(
                        context,
                        title: 'Logement du mandat',
                        hint: 'Référence du lot ou nom du bien',
                        viewModel: widget.units,
                        titleOf: (unit) => unit.label,
                      );
                      if (unit != null) setState(() => _unit = unit);
                    },
                  ),
                ),
                _StartAndDuration(
                  start: _start,
                  duration: _duration,
                  invalid: _submitted && _start == null,
                  onStart: (date) => setState(() => _start = date),
                  onDuration: (months) => setState(() => _duration = months),
                ),
                KitFieldRow(
                  label: 'Commission de gestion',
                  required: true,
                  child: UnitField(
                    controller: _commission,
                    unit: '% HT',
                    hint: '7',
                    label: 'Commission de gestion',
                    invalid: _submitted && _bps == null,
                  ),
                ),
                if (_error case final message?) SheetError(message: message),
              ],
            ),
          const Text(
            'Le mandat est créé en brouillon : les logements, les conditions détaillées et la signature se complètent sur sa fiche.',
            style: KitText.tiny,
          ),
        ],
      );
    },
  );
}

class const _StartAndDuration({
  required final DateTime? start,
  required final int duration,
  required final bool invalid,
  required final ValueChanged<DateTime> onStart,
  required final ValueChanged<int> onDuration,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KitLabel('Début', required: true, small: true),
                SizedBox(
                  height: 34,
                  child: MandateDateField(
                    value: start,
                    invalid: invalid,
                    label: 'Début du mandat',
                    first: DateTime(2000),
                    last: DateTime(2100, 12, 31),
                    onChanged: onStart,
                  ),
                ),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 13, thickness: 1, color: KitColors.line),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
              children: [
                const KitLabel('Durée', small: true),
                KitSegments<int>(
                  label: 'Durée',
                  options: [
                    for (final months in _durations) (months, '$months mois'),
                  ],
                  selected: duration,
                  onSelected: onDuration,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class const _Owners({
  required final LoadState<List<PartyOption>> state,
  required final PartyOption? selected,
  required final TextEditingController query,
  required final ValueChanged<String> onQuery,
  required final VoidCallback onRetry,
  required final ValueChanged<PartyOption> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = state.dataOrNull;
    if (items == null) {
      return switch (state) {
        Failed<List<PartyOption>>(:final message) => _Retry(
          message: message,
          onRetry: onRetry,
        ),
        _ => const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: LinearProgressIndicator(minHeight: 2),
        ),
      };
    }
    final searching = query.text.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (items.length > _ownersWithSearch || searching)
          KitSearchField(
            controller: query,
            onChanged: onQuery,
            hint: 'Nom du propriétaire',
          ),
        if (items.isEmpty)
          const Text('Aucun propriétaire trouvé.', style: KitText.sub)
        else
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              border: Border.all(color: KitColors.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: KitColors.line,
                      ),
                    _OwnerRadio(
                      label: items[i].name,
                      selected: items[i].id == selected?.id,
                      onTap: () => onPick(items[i]),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class const _OwnerRadio({
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? KitColors.accent : Colors.transparent,
                  border: Border.all(
                    color: selected ? KitColors.accent : KitColors.control,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        KitIcons.check,
                        size: 12,
                        color: KitColors.white,
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  label,
                  style: KitText.title.copyWith(fontSize: 13, height: 18 / 13),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class const _Retry({
  required final String message,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      Text(message, textAlign: TextAlign.center, style: KitText.error),
      KitTextButton(label: 'Réessayer', onPressed: onRetry),
    ],
  );
}

class const _MissingDefaults({required final VoidCallback onOpen})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      const Text(
        'Les honoraires par défaut de l’agence ne sont pas encore définis : ils servent de base aux conditions d’un nouveau mandat.',
        style: KitText.sub,
      ),
      KitTextButton(
        label: 'Définir les honoraires par défaut',
        onPressed: onOpen,
      ),
    ],
  );
}
