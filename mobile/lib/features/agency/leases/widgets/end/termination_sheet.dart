import 'package:flutter/material.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/date_wheel.dart';
import '../../../kit/kit_controls.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_end_context.dart';
import '../../models/lease_end_dates.dart';
import '../../models/lease_enums.dart';
import '../../viewmodels/lease_termination_viewmodel.dart';
import 'end_icons.dart';
import 'end_lease_summary.dart';
import 'end_sheet_frame.dart';
import 'termination_parts.dart';

/// Feuille « Motif de résiliation » : résilier en deux temps (motif, puis
/// contrôles préalables) ou enregistrer un congé. Elle se ferme avec le
/// message de réussite à annoncer.
class const TerminationSheet({
  super.key,
  required final LeaseTerminationViewModel viewModel,
  required final DateTime today,
  final int initialMode = 0,
}) extends StatefulWidget {
  @override
  State<TerminationSheet> createState() => _TerminationSheetState();
}

class _TerminationSheetState() extends State<TerminationSheet> {
  late int _mode = widget.initialMode;
  int _step = 1;
  int _reason = -1;
  DateTime? _ends;
  NoticeGivenBy _by = NoticeGivenBy.tenant;
  NoticeGivenBy _noticeBy = NoticeGivenBy.tenant;
  int _noticeReason = -1;
  DateTime? _received;
  DateTime? _departure;
  bool _truceOk = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ends = widget.today;
    _received = widget.today;
  }

  LeaseEndContext get _end => widget.viewModel.state.dataOrNull!;

  bool get _amicable => _reason == TerminationTexts.amicableIndex;

  bool get _truce =>
      _mode == 0 &&
      _reason == TerminationTexts.nonPaymentIndex &&
      _ends != null &&
      LeaseEndDates.isWinterMonth(_ends!);

  DateTime? get _minDeparture {
    final received = _received;
    final months = _end.noticeMonths(_noticeBy);
    if (received == null || months == null) return null;
    return LeaseEndDates.addMonths(received, months);
  }

  void _setError(String? message) => setState(() => _error = message);

  Future<DateTime?> _pick({
    required DateTime? current,
    required DateTime first,
    required DateTime last,
  }) {
    final initial = current ?? widget.today;
    return showWheelDate(
      context: context,
      initialDate: initial.isBefore(first)
          ? first
          : (initial.isAfter(last) ? last : initial),
      firstDate: first,
      lastDate: last,
    );
  }

  DateTime get _farLimit {
    final lease = _end.lease;
    return lease.summary.endDate ?? DateTime(widget.today.year + 30);
  }

  Future<void> _pickEnd() async {
    final lease = _end.lease;
    final picked = await _pick(
      current: _ends,
      first: LeaseEndDates.nextDay(lease.summary.startsOn),
      last: _farLimit,
    );
    if (picked != null) {
      setState(() {
        _ends = LeaseEndDates.day(picked);
        _error = null;
      });
    }
  }

  Future<void> _pickReceived() async {
    final lease = _end.lease;
    final picked = await _pick(
      current: _received,
      first: lease.signedOn ?? lease.summary.startsOn,
      last: widget.today,
    );
    if (picked != null) {
      setState(() {
        _received = LeaseEndDates.day(picked);
        _error = null;
      });
    }
  }

  Future<void> _pickDeparture() async {
    final picked = await _pick(
      current: _departure ?? _minDeparture,
      first: _received ?? _end.lease.summary.startsOn,
      last: DateTime(widget.today.year + 30),
    );
    if (picked != null) {
      setState(() {
        _departure = LeaseEndDates.day(picked);
        _error = null;
      });
    }
  }

  void _close([String? message]) => Navigator.of(context).pop(message);

  void _back() => _step == 2
      ? setState(() {
          _step = 1;
          _error = null;
        })
      : _close();

  Future<void> _submit() async {
    if (_mode == 0) return _submitTermination();
    return _submitNotice();
  }

  Future<void> _submitTermination() async {
    if (_step == 1) {
      if (_reason < 0) {
        return _setError('Sélectionnez un motif de résiliation.');
      }
      if (_ends == null) return _setError('Indiquez la date de fin du bail.');
      setState(() {
        _step = 2;
        _error = null;
        _truceOk = false;
      });
      return;
    }
    if (_truce && !_truceOk) return _setError(TerminationTexts.winterRequired);
    final result = await widget.viewModel.terminate(
      endsOn: _ends!,
      reason: TerminationTexts.reasons[_reason],
      requestedBy: _by,
    );
    _finish(result, 'Locataire sorti avec succès');
  }

  Future<void> _submitNotice() async {
    const missing = 'Sélectionnez un motif et une date de réception du congé.';
    if (_noticeReason < 0 || _received == null) return _setError(missing);
    final minimum = _minDeparture;
    final departure = _departure;
    if (departure != null && minimum != null && departure.isBefore(minimum)) {
      return _setError(
        'Le départ ne peut précéder le ${Formatters.dateLong(minimum)}.',
      );
    }
    final replace = _end.hasNoticeRecorded;
    final result = await widget.viewModel.recordNotice(
      givenBy: _noticeBy,
      receivedOn: _received!,
      reason: (_noticeBy == NoticeGivenBy.tenant
          ? TerminationTexts.tenantNoticeReasons
          : TerminationTexts.landlordNoticeReasons)[_noticeReason],
      replace: replace,
      departureOn: departure,
    );
    _finish(result, 'Congé enregistré avec succès');
  }

  void _finish(WriteResult result, String success) {
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        _close(success);
      case WriteRefused(:final message):
        _setError(message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final failed = _end.failedChecks;
        final onChecks = _mode == 0 && _step == 2;
        final onNotice = _mode == 1;
        return EndSheetFrame(
          title: onChecks
              ? (failed > 0 ? 'Vérifications requises' : 'Tout est en ordre')
              : (onNotice ? 'Donner congé' : 'Motif de résiliation'),
          icon: onChecks
              ? (failed > 0 ? EndIcons.warning : EndIcons.done)
              : (onNotice ? EndIcons.mail : EndIcons.document),
          iconColor: onChecks && failed > 0
              ? KitColors.error
              : KitColors.okDark,
          error: _error,
          busy: widget.viewModel.busy,
          backLabel: onChecks ? 'Retour' : 'Annuler',
          onBack: _back,
          mainLabel: onChecks
              ? (failed > 0 ? 'Forcer la résiliation' : 'Confirmer')
              : (onNotice ? 'Enregistrer le congé' : 'Continuer'),
          danger: onChecks && failed > 0,
          onMain: _submit,
          onClose: _close,
          children: [
            if (!onChecks)
              KitSegments<int>(
                label: 'Type de fin de bail',
                options: const [(0, 'Résilier'), (1, 'Donner congé')],
                selected: _mode,
                onSelected: (mode) => setState(() {
                  _mode = mode;
                  _step = 1;
                  _error = null;
                }),
              ),
            if (_mode == 0 && _step == 1) ..._terminationFields(),
            if (onChecks) ..._checks(failed),
            if (onNotice) ..._noticeFields(),
          ],
        );
      },
    );
  }

  List<Widget> _terminationFields() => [
    KitFieldGroup(
      children: [
        KitFieldColumn(
          label: 'Motif de résiliation',
          required: true,
          child: EndOptionList(
            options: TerminationTexts.reasons,
            selected: _reason,
            onSelected: (index) => setState(() {
              _reason = index;
              _error = null;
            }),
          ),
        ),
        KitFieldRow(
          label: 'Date de fin du bail',
          required: true,
          child: KitPickField(
            value: EndFormat.slash(_ends),
            placeholder: 'jj/mm/aaaa',
            semanticLabel: 'Date de fin du bail',
            trailing: EndIcons.calendar,
            onTap: _pickEnd,
          ),
        ),
        if (!_amicable || !_end.hasNoticeRecorded)
          KitFieldColumn(
            label: 'Demandée par',
            child: KitSegments<NoticeGivenBy>(
              label: 'Demandée par',
              options: [
                for (final by in NoticeGivenBy.values) (by, givenByLabel(by)),
              ],
              selected: _by,
              onSelected: (by) => setState(() => _by = by),
            ),
          ),
      ],
    ),
    if (_truce)
      KitNote(
        text: TerminationTexts.truceNote,
        icon: EndIcons.truce,
        color: KitColors.night,
      ),
  ];

  List<Widget> _checks(int failed) => [
    Text(
      failed > 0
          ? 'Des vérifications n’ont pas été effectuées. Vous pouvez forcer '
                'la résiliation, mais c’est déconseillé.'
          : 'Les contrôles préalables sont validés.',
      style: KitText.sub,
    ),
    TerminationChecks(checks: _end.checks),
    if (_truce)
      EndOptionRow(
        label: TerminationTexts.winterConfirm,
        selected: _truceOk,
        checkbox: true,
        onTap: () => setState(() {
          _truceOk = !_truceOk;
          _error = null;
        }),
      ),
  ];

  List<Widget> _noticeFields() {
    final minimum = _minDeparture;
    final months = _end.noticeMonths(_noticeBy);
    final reasons = _noticeBy == NoticeGivenBy.tenant
        ? TerminationTexts.tenantNoticeReasons
        : TerminationTexts.landlordNoticeReasons;
    final who = _noticeBy == NoticeGivenBy.tenant
        ? 'du locataire'
        : 'du bailleur';
    final note = months == null
        ? 'Le délai de préavis légal est vérifié par le serveur à l’enregistrement.'
        : 'Préavis $who : $months mois · départ au plus tôt le '
              '${minimum == null ? '—' : Formatters.dateLong(minimum)}.';
    return [
      KitFieldGroup(
        children: [
          KitFieldColumn(
            label: 'Congé donné par',
            child: KitSegments<NoticeGivenBy>(
              label: 'Congé donné par',
              options: [
                for (final by in NoticeGivenBy.values) (by, givenByLabel(by)),
              ],
              selected: _noticeBy,
              onSelected: (by) => setState(() {
                _noticeBy = by;
                _noticeReason = -1;
                _departure = null;
              }),
            ),
          ),
          KitFieldColumn(
            label: 'Motif du congé',
            required: true,
            child: EndOptionList(
              options: reasons,
              selected: _noticeReason,
              onSelected: (index) => setState(() {
                _noticeReason = index;
                _error = null;
              }),
            ),
          ),
          KitFieldPair(
            leftLabel: 'Reçu le',
            leftRequired: true,
            left: EndDateCell(
              label: 'Reçu le',
              value: EndFormat.slash(_received),
              placeholder: 'jj/mm/aaaa',
              onTap: _pickReceived,
            ),
            rightLabel: 'Départ le',
            right: EndDateCell(
              label: 'Départ le',
              value: EndFormat.slash(_departure ?? minimum),
              placeholder: 'jj/mm/aaaa',
              onTap: _pickDeparture,
              invalid:
                  _departure != null &&
                  minimum != null &&
                  _departure!.isBefore(minimum),
            ),
          ),
        ],
      ),
      KitNote(text: note, icon: EndIcons.note),
    ];
  }
}
