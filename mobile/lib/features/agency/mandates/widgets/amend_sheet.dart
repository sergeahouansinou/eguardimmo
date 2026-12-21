import 'package:flutter/material.dart';

import '../../../../core/widgets/form_sheet.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_terms.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import 'file_chooser.dart';
import 'form_fields.dart';
import 'terms_form.dart';

class const AmendSheet({
  super.key,
  required final MandateTerms current,
  required final String currency,
  required final MandateFilesViewModel files,
}) extends StatefulWidget {
  @override
  State<AmendSheet> createState() => _AmendSheetState();
}

class _AmendSheetState() extends State<AmendSheet> {
  late final _terms = TermsFormController.fromTerms(
    widget.current,
    widget.currency,
  );
  DateTime? _effectiveOn;
  ChosenFile? _file;
  String? _error;
  String? _fileError;

  @override
  void dispose() {
    _terms.dispose();
    super.dispose();
  }

  void _submit() {
    final input = _terms.validate();
    final effective = _effectiveOn;
    final file = _file;
    setState(() {
      _error = null;
      _fileError = file == null
          ? 'Joignez l’avenant signé par le mandant.'
          : null;
    });
    if (input == null) return;
    if (effective == null) {
      setState(() => _error = 'Indiquez la date d’effet.');
      return;
    }
    final command = _changes(input, effective, file);
    if (command == null) {
      setState(() => _error = 'Modifiez au moins une condition.');
      return;
    }
    if (file != null) Navigator.of(context).pop(command);
  }

  AmendCommand? _changes(
    TermsInput input,
    DateTime effective,
    ChosenFile? file,
  ) {
    final current = widget.current;
    final kindChanged = input.feeKind != current.feeKind;
    final percent = input.feeKind == FeeKind.percentage;
    final rateChanged =
        percent &&
        (kindChanged || input.feeBasisPoints != current.feeBasisPoints);
    final flatChanged =
        !percent &&
        (kindChanged || input.feeFlatMinor != current.feeFlatAmount?.minor);
    final baseChanged = input.feeBase != (current.feeBase ?? FeeBase.rent);
    final taxChanged = input.taxMode != current.taxMode;
    final minimumChanged = input.feeMinimumMinor != current.feeMinimum.minor;
    final dayChanged = input.payoutDay != current.payoutDay;
    final worksChanged = input.worksLimitMinor != current.worksLimit.minor;
    final any =
        kindChanged ||
        rateChanged ||
        flatChanged ||
        baseChanged ||
        taxChanged ||
        minimumChanged ||
        dayChanged ||
        worksChanged;
    if (!any) return null;
    return AmendCommand(
      effectiveOn: effective,
      signedFileId: file?.id ?? '',
      feeKind: kindChanged ? input.feeKind : null,
      feeBasisPoints: rateChanged ? input.feeBasisPoints : null,
      feeFlatMinor: flatChanged ? input.feeFlatMinor : null,
      payoutDay: dayChanged ? input.payoutDay : null,
      worksLimitMinor: worksChanged ? input.worksLimitMinor : null,
      feeBase: baseChanged ? input.feeBase : null,
      feeMinimumMinor: minimumChanged ? input.feeMinimumMinor : null,
      taxMode: taxChanged ? input.taxMode : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return FormSheet(
      title: 'Avenant aux honoraires',
      error: _error,
      submitLabel: 'Continuer',
      onSubmit: _submit,
      children: [
        DateField(
          label: 'Date d’effet',
          value: _effectiveOn,
          firstDate: DateTime(now.year, now.month, now.day),
          lastDate: DateTime(2200, 12, 31),
          onChanged: (date) => setState(() => _effectiveOn = date),
        ),
        TermsFormFields(controller: _terms, withRates: false),
        FileChooser(
          title: 'Avenant signé',
          files: widget.files,
          chosen: _file,
          error: _fileError,
          onChanged: (file) => setState(() => _file = file),
        ),
      ],
    );
  }
}
