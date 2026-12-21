import 'package:flutter/material.dart';

import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../forms/date_field.dart';
import '../../forms/number_input.dart';
import '../../forms/select_field.dart';
import '../../shared/lookup_models.dart';
import '../../shared/lookup_service.dart';
import '../../shared/remote_picker.dart';
import '../models/ownership.dart';
import '../viewmodels/unit_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import 'create_party_sheet.dart';

Future<void> showAddOwnershipSheet(
  BuildContext context, {
  required OwnershipsViewModel ownerships,
  required LookupService lookup,
}) => showAppSheet<void>(
  context,
  builder: (_) => _AddOwnershipSheet(ownerships: ownerships, lookup: lookup),
);

class const _AddOwnershipSheet({
  required final OwnershipsViewModel ownerships,
  required final LookupService lookup,
}) extends StatefulWidget {
  @override
  State<_AddOwnershipSheet> createState() => _AddOwnershipSheetState();
}

class _AddOwnershipSheetState() extends State<_AddOwnershipSheet> {
  final _share = TextEditingController(text: '100');
  SelectOption<PartyOption>? _party;
  OwnershipNature _nature = OwnershipNature.full;
  DateTime _from = DateTime.now();
  DateTime? _to;
  String? _partyError;
  String? _shareError;
  String? _toError;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _share.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final basisPoints = NumberInput.minor(_share.text, decimals: 2);
    final to = _to;
    setState(() {
      _partyError = _party == null ? 'Choisissez un contact.' : null;
      _shareError =
          basisPoints == null || basisPoints < 1 || basisPoints > 10000
          ? 'Part entre 0,01 % et 100 %.'
          : null;
      _toError = to != null && !to.isAfter(_from)
          ? 'La fin doit suivre le début.'
          : null;
      _error = null;
    });
    final party = _party;
    if (party == null ||
        basisPoints == null ||
        _shareError != null ||
        _toError != null) {
      return;
    }
    setState(() => _busy = true);
    final outcome = await widget.ownerships.add(
      partyId: party.value.id,
      shareBp: basisPoints,
      nature: _nature,
      validFrom: _from,
      validTo: to,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (outcome) {
      case WriteSaved():
        Navigator.of(context).pop();
      case WriteRejected(:final message):
        setState(() => _error = message);
      case WriteSkipped():
        break;
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Ajouter un propriétaire',
    submitLabel: _busy ? 'Ajout…' : 'Ajouter',
    error: _error,
    onSubmit: _submit,
    children: [
      RemotePickerField<PartyOption>(
        label: 'Propriétaire',
        valueLabel: _party?.label,
        value: _party?.value,
        errorText: _partyError,
        createLabel: 'Nouveau contact',
        search: (query) async => [
          for (final party in await widget.lookup.parties(
            widget.ownerships.organization,
            q: query,
          ))
            SelectOption(value: party, label: party.name, hint: party.contact),
        ],
        onCreate: (context) => showCreatePartySheet(
          context,
          lookup: widget.lookup,
          organization: widget.ownerships.organization,
        ),
        onChanged: (option) => setState(() => _party = option),
      ),
      AppTextField(
        label: 'Part (%)',
        placeholder: '100',
        controller: _share,
        errorText: _shareError,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      SelectField<OwnershipNature>(
        label: 'Nature',
        value: _nature,
        options: [
          for (final nature in OwnershipNature.values)
            SelectOption(value: nature, label: nature.label),
        ],
        onChanged: (nature) => setState(() => _nature = nature ?? _nature),
      ),
      DateField(
        label: 'Début',
        value: _from,
        onChanged: (day) => setState(() => _from = day ?? _from),
      ),
      DateField(
        label: 'Fin (facultative)',
        value: _to,
        placeholder: 'Sans date de fin',
        clearable: true,
        errorText: _toError,
        onChanged: (day) => setState(() => _to = day),
      ),
    ],
  );
}

Future<void> showEndOwnershipSheet(
  BuildContext context, {
  required OwnershipsViewModel ownerships,
  required Ownership ownership,
  required String partyName,
}) => showAppSheet<void>(
  context,
  builder: (_) => _EndOwnershipSheet(
    ownerships: ownerships,
    ownership: ownership,
    partyName: partyName,
  ),
);

class const _EndOwnershipSheet({
  required final OwnershipsViewModel ownerships,
  required final Ownership ownership,
  required final String partyName,
}) extends StatefulWidget {
  @override
  State<_EndOwnershipSheet> createState() => _EndOwnershipSheetState();
}

class _EndOwnershipSheetState() extends State<_EndOwnershipSheet> {
  DateTime _day = DateTime.now();
  String? _dayError;
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    if (!_day.isAfter(widget.ownership.validFrom)) {
      setState(() => _dayError = 'La fin doit suivre le début.');
      return;
    }
    setState(() {
      _dayError = null;
      _error = null;
      _busy = true;
    });
    final outcome = await widget.ownerships.end(widget.ownership, _day);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (outcome) {
      case WriteSaved():
        Navigator.of(context).pop();
      case WriteRejected(:final message):
        setState(() => _error = message);
      case WriteSkipped():
        break;
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Clôturer la part de ${widget.partyName}',
    submitLabel: _busy ? 'Clôture…' : 'Clôturer',
    error: _error,
    onSubmit: _submit,
    children: [
      DateField(
        label: 'Date de fin',
        value: _day,
        errorText: _dayError,
        onChanged: (day) => setState(() => _day = day ?? _day),
      ),
    ],
  );
}
