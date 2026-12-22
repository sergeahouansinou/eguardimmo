import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../kit/kit_fields.dart';
import '../display/mandate_labels.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_format.dart';
import '../models/mandate_terms.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import 'file_choice.dart';
import 'sheet_parts.dart';

/// « Modifier les conditions » : un avenant aux honoraires. Seules les
/// conditions changées sont envoyées ; l'avenant signé est exigé par le
/// serveur.
class const TermsSheet({
  super.key,
  required final MandateTerms current,
  required final String currency,
  required final MandateFilesViewModel files,
  required final Future<WriteResult> Function(AmendCommand command) onSubmit,
}) extends StatefulWidget {
  @override
  State<TermsSheet> createState() => _TermsSheetState();
}

class _TermsSheetState() extends State<TermsSheet> {
  late final _rate = TextEditingController(
    text: widget.current.feeKind == FeeKind.percentage
        ? BasisPoints.input(widget.current.feeBasisPoints ?? 0)
        : MinorUnits.input(
            widget.current.feeFlatAmount?.minor ?? 0,
            widget.currency,
          ),
  );
  late final _minimum = TextEditingController(
    text: MinorUnits.input(widget.current.feeMinimum.minor, widget.currency),
  );
  late final _day = TextEditingController(text: '${widget.current.payoutDay}');
  late DateTime? _effective = _initialEffective();
  ChosenFile? _file;
  String? _error;
  String? _field;
  bool _busy = false;

  bool get _flat => widget.current.feeKind == FeeKind.flat;

  DateTime _initialEffective() {
    final today = mandateToday();
    final after = widget.current.validFrom.add(const Duration(days: 1));
    return today.isAfter(after) ? today : after;
  }

  @override
  void dispose() {
    _rate.dispose();
    _minimum.dispose();
    _day.dispose();
    super.dispose();
  }

  void _fail(String field, String message) => setState(() {
    _field = field;
    _error = message;
  });

  Future<void> _submit() async {
    final current = widget.current;
    final currency = widget.currency;
    int? bps;
    int? flat;
    if (_flat) {
      flat = MinorUnits.parse(_rate.text, currency);
      if (flat == null) {
        return _fail(
          'rate',
          'Le forfait mensuel doit être un montant positif.',
        );
      }
    } else {
      bps = BasisPoints.parse(_rate.text);
      if (bps == null || bps <= 0 || bps > 2000) {
        return _fail(
          'rate',
          'La commission doit être comprise entre 0 % et 20 %.',
        );
      }
    }
    final minimum = MinorUnits.parse(_minimum.text, currency);
    if (minimum == null) {
      return _fail(
        'minimum',
        'Le minimum mensuel doit être un montant positif.',
      );
    }
    final day = int.tryParse(_day.text.trim());
    if (day == null || day < 1 || day > 28) {
      return _fail(
        'day',
        'Le jour de reversement doit être compris entre 1 et 28.',
      );
    }
    final effective = _effective;
    if (effective == null || !effective.isAfter(current.validFrom)) {
      return _fail(
        'effective',
        'La date d’effet doit être postérieure au début de la version en cours.',
      );
    }
    if (effective.isBefore(mandateToday())) {
      return _fail(
        'effective',
        'La date d’effet ne peut pas être dans le passé.',
      );
    }
    final file = _file;
    if (file == null) {
      return _fail('file', 'Joignez l’avenant signé par le mandant.');
    }
    final rateChanged = _flat
        ? flat != current.feeFlatAmount?.minor
        : bps != current.feeBasisPoints;
    final minimumChanged = minimum != current.feeMinimum.minor;
    final dayChanged = day != current.payoutDay;
    if (!rateChanged && !minimumChanged && !dayChanged) {
      return _fail('rate', 'Modifiez au moins une condition.');
    }
    setState(() {
      _busy = true;
      _error = null;
      _field = null;
    });
    final result = await widget.onSubmit(
      AmendCommand(
        effectiveOn: effective,
        signedFileId: file.id,
        feeBasisPoints: rateChanged && !_flat ? bps : null,
        feeFlatMinor: rateChanged && _flat ? flat : null,
        feeMinimumMinor: minimumChanged ? minimum : null,
        payoutDay: dayChanged ? day : null,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
      case WriteIgnored():
        setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final symbol = NumberFormat.simpleCurrency(
      locale: 'fr_FR',
      name: widget.currency,
    ).currencySymbol;
    return MandateSheet(
      title: 'Modifier les conditions',
      confirmLabel: 'Enregistrer l’avenant',
      busy: _busy,
      onConfirm: _submit,
      children: [
        KitFieldGroup(
          children: [
            KitFieldPair(
              leftLabel: _flat ? 'Forfait' : 'Commission',
              leftRequired: true,
              left: UnitField(
                controller: _rate,
                unit: _flat ? '$symbol / mois' : '%',
                hint: _flat ? '45' : '7',
                label: _flat ? 'Forfait mensuel' : 'Commission',
                invalid: _field == 'rate',
              ),
              rightLabel: 'Minimum',
              rightRequired: true,
              right: UnitField(
                controller: _minimum,
                unit: symbol,
                hint: '30',
                label: 'Minimum mensuel',
                invalid: _field == 'minimum',
              ),
            ),
            KitFieldPair(
              leftLabel: 'Effet au',
              leftRequired: true,
              left: MandateDateField(
                value: _effective,
                label: 'Date d’effet',
                invalid: _field == 'effective',
                first: DateTime(2000),
                last: DateTime(2200, 12, 31),
                onChanged: (date) => setState(() => _effective = date),
              ),
              rightLabel: 'Reversement le',
              rightRequired: true,
              right: UnitField(
                controller: _day,
                unit: 'du mois',
                hint: '10',
                label: 'Jour de reversement',
                integer: true,
                invalid: _field == 'day',
              ),
            ),
            KitFieldRow(
              label: 'Avenant signé',
              required: true,
              child: FileChoiceField(
                chosen: _file,
                placeholder: 'Joindre le fichier signé',
                label: 'Avenant signé',
                invalid: _field == 'file',
                onTap: () async {
                  final chosen = await showFileChoice(
                    context,
                    files: widget.files,
                  );
                  if (chosen != null) setState(() => _file = chosen);
                },
              ),
            ),
            if (_error case final message?) SheetError(message: message),
          ],
        ),
      ],
    );
  }
}
