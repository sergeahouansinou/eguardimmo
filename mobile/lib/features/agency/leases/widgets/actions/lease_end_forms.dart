import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/date_field.dart';
import '../../../forms/form_page.dart';
import '../../../forms/select_field.dart';
import '../../../forms/toggle_field.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../../viewmodels/lease_viewmodel.dart';
import '../form/lease_text_field.dart';
import 'action_form_state.dart';

class const LeaseNoticeForm({
  super.key,
  required final Lease lease,
  final String? noticeRequestId,
}) extends StatefulWidget {
  @override
  State<LeaseNoticeForm> createState() => _LeaseNoticeFormState();
}

class _LeaseNoticeFormState()
    extends State<LeaseNoticeForm>
    with ActionFormState<LeaseNoticeForm> {
  late NoticeGivenBy _givenBy = widget.noticeRequestId != null
      ? NoticeGivenBy.tenant
      : widget.lease.notice?.givenBy ?? NoticeGivenBy.tenant;
  late DateTime? _receivedOn = dayOf(context.read<AppClock>().now());
  DateTime? _departureOn;
  late bool _replace = widget.lease.notice != null;
  String _reason = '';

  Future<void> _submit() async {
    final received = _receivedOn;
    if (received == null) {
      return fail('Indiquez la date de réception du congé.');
    }
    if (received.isAfter(dayOf(context.read<AppClock>().now()))) {
      return fail('La date de réception ne peut pas être dans le futur.');
    }
    final departure = _departureOn;
    if (departure != null && !departure.isAfter(received)) {
      return fail('Le départ doit suivre la date de réception.');
    }
    final reason = _reason.trim();
    if (reason.length < 3) {
      return fail('Indiquez le motif du congé (3 caractères au moins).');
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.recordNotice(
        givenBy: _givenBy,
        receivedOn: received,
        departureOn: departure,
        reason: reason,
        replace: _replace,
        noticeRequestId: widget.noticeRequestId,
      ),
      'Préavis enregistré.',
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: LeaseActionKind.notice.title,
    fallbackRoute: RouteName.agencyLeasesHome,
    submitLabel: 'Enregistrer le préavis',
    busy: context.watch<LeaseViewModel>().busy,
    error: error,
    onSubmit: _submit,
    children: [
      if (widget.lease.notice case final notice?)
        InlineMessage(
          message:
              'Un préavis reçu le ${Formatters.dateLong(notice.receivedOn)} existe déjà. L’enregistrer à nouveau le remplace.',
          tone: PillTone.warning,
        ),
      SelectField<NoticeGivenBy>(
        label: 'Congé donné par',
        options: [
          for (final who in NoticeGivenBy.values)
            if (widget.noticeRequestId == null || who == _givenBy)
              SelectOption(value: who, label: who.label),
        ],
        value: _givenBy,
        onChanged: (who) => setState(() => _givenBy = who ?? _givenBy),
      ),
      DateField(
        label: 'Congé reçu le',
        value: _receivedOn,
        lastDate: dayOf(context.read<AppClock>().now()),
        errorText: fieldError('notice_received_on'),
        onChanged: (date) => setState(() => _receivedOn = date),
      ),
      DateField(
        label: 'Date de départ (facultatif)',
        value: _departureOn,
        clearable: true,
        lastDate: DateTime(2100, 12, 31),
        errorText: fieldError('notice_departure_on'),
        onChanged: (date) => setState(() => _departureOn = date),
      ),
      const InlineMessage(
        message:
            'Sans date, le départ est fixé au minimum légal du régime '
            '(locataire) ou au terme du bail (bailleur).',
        tone: PillTone.info,
      ),
      LeaseTextField(
        label: 'Motif',
        placeholder: 'Mutation professionnelle',
        initial: _reason,
        maxLength: 255,
        errorText: fieldError('termination_reason'),
        onChanged: (text) => _reason = text,
      ),
      if (widget.lease.notice != null)
        ToggleField(
          label: 'Remplacer le préavis existant',
          value: _replace,
          onChanged: (value) => setState(() => _replace = value),
        ),
    ],
  );
}
