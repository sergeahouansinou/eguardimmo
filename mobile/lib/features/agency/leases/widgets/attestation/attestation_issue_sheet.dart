import 'package:flutter/material.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/widgets/date_wheel.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_end_dates.dart';
import '../../viewmodels/lease_attestation_viewmodel.dart';
import '../end/end_icons.dart';
import '../end/end_sheet_frame.dart';

/// Période d'une attestation de loyer : l'émission crée un document numéroté
/// et inaltérable, elle n'est jamais lancée sans cette confirmation.
class const AttestationIssueSheet({
  super.key,
  required final LeaseAttestationViewModel viewModel,
  required final DateTime leaseStart,
  required final DateTime today,
}) extends StatefulWidget {
  static const message = 'Attestation émise';

  @override
  State<AttestationIssueSheet> createState() => _AttestationIssueSheetState();
}

class _AttestationIssueSheetState() extends State<AttestationIssueSheet> {
  late DateTime _end = widget.today;
  late DateTime _start = () {
    final back = LeaseEndDates.nextDay(
      LeaseEndDates.addMonths(widget.today, -12),
    );
    return back.isBefore(widget.leaseStart) ? widget.leaseStart : back;
  }();
  String? _error;

  Future<void> _pick({required bool start}) async {
    final first = start ? widget.leaseStart : _start;
    final last = start ? _end : widget.today;
    final current = start ? _start : _end;
    final picked = await showWheelDate(
      context: context,
      initialDate: current.isBefore(first)
          ? first
          : (current.isAfter(last) ? last : current),
      firstDate: first,
      lastDate: last,
    );
    if (picked == null) return;
    setState(() {
      final day = LeaseEndDates.day(picked);
      if (start) {
        _start = day;
      } else {
        _end = day;
      }
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!LeaseEndDates.addMonths(_start, 24).isAfter(_end)) {
      return setState(
        () => _error = 'La période ne peut pas dépasser 24 mois.',
      );
    }
    final result = await widget.viewModel.issue(
      periodStart: _start,
      periodEnd: _end,
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(AttestationIssueSheet.message);
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) => EndSheetFrame(
        title: 'Attestation de loyer à jour',
        icon: EndIcons.document,
        iconColor: KitColors.okDark,
        error: _error,
        busy: widget.viewModel.busy,
        backLabel: 'Annuler',
        onBack: () => Navigator.of(context).pop(),
        mainLabel: 'Émettre',
        onMain: _submit,
        onClose: () => Navigator.of(context).pop(),
        children: [
          KitFieldGroup(
            children: [
              KitFieldRow(
                label: 'Période du',
                required: true,
                child: KitPickField(
                  value: EndFormat.slash(_start),
                  placeholder: 'jj/mm/aaaa',
                  semanticLabel: 'Début de la période',
                  trailing: EndIcons.calendar,
                  onTap: () => _pick(start: true),
                ),
              ),
              KitFieldRow(
                label: 'Période au',
                required: true,
                child: KitPickField(
                  value: EndFormat.slash(_end),
                  placeholder: 'jj/mm/aaaa',
                  semanticLabel: 'Fin de la période',
                  trailing: EndIcons.calendar,
                  onTap: () => _pick(start: false),
                ),
              ),
            ],
          ),
          const KitNote(
            text:
                'L’émission crée un document numéroté et inaltérable, attestant '
                'des loyers et charges réglés sur la période.',
            icon: EndIcons.note,
          ),
        ],
      ),
    );
  }
}
