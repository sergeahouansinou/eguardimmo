import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/date_field.dart';
import '../../../forms/form_page.dart';
import '../../../forms/number_input.dart';
import '../../../forms/toggle_field.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../../viewmodels/lease_viewmodel.dart';
import '../form/lease_text_field.dart';
import 'action_form_state.dart';
import 'term_amount_fields.dart';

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
      ChipRow(
        children: [
          for (final who in NoticeGivenBy.values)
            AppChoiceChip(
              label: who.label,
              selected: _givenBy == who,
              onSelected: widget.noticeRequestId != null
                  ? () {}
                  : () => setState(() => _givenBy = who),
            ),
        ],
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

class const LeaseTerminateForm({super.key, required final Lease lease})
    extends StatefulWidget {
  @override
  State<LeaseTerminateForm> createState() => _LeaseTerminateFormState();
}

class _LeaseTerminateFormState()
    extends State<LeaseTerminateForm>
    with ActionFormState<LeaseTerminateForm> {
  late DateTime? _lastDay = widget.lease.notice?.lastDay;
  late bool _amicable = widget.lease.notice == null;
  NoticeGivenBy _requestedBy = NoticeGivenBy.tenant;
  String _reason = '';

  Future<void> _submit() async {
    final last = _lastDay;
    final hasNotice = widget.lease.notice != null;
    if (last == null && !hasNotice) {
      return fail('Indiquez le dernier jour d’occupation.');
    }
    final reason = _reason.trim();
    if (_amicable && reason.length < 3) {
      return fail(
        'Indiquez le motif de la résiliation amiable (3 caractères au moins).',
      );
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.terminate(
        amicable: _amicable,
        endsOn: last == null ? null : nextDay(last),
        reason: _amicable ? reason : null,
        requestedBy: _amicable && !hasNotice ? _requestedBy : null,
      ),
      'Bail résilié.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final notice = widget.lease.notice;
    return FormPage(
      title: LeaseActionKind.terminate.title,
      fallbackRoute: RouteName.agencyLeasesHome,
      submitLabel: 'Résilier le bail',
      busy: context.watch<LeaseViewModel>().busy,
      error: error,
      onSubmit: _submit,
      children: [
        InlineMessage(
          message: notice == null
              ? 'Aucun préavis n’est enregistré : la résiliation est amiable et la date est à saisir.'
              : 'Préavis reçu le ${Formatters.dateLong(notice.receivedOn)}${notice.lastDay == null ? '' : ', dernier jour le ${Formatters.dateLong(notice.lastDay!)}'}.',
          tone: PillTone.info,
        ),
        DateField(
          label: 'Dernier jour d’occupation',
          value: _lastDay,
          clearable: notice != null,
          lastDate: DateTime(2100, 12, 31),
          errorText: fieldError('ends_on'),
          onChanged: (date) => setState(() => _lastDay = date),
        ),
        if (notice != null)
          ToggleField(
            label: 'Résiliation amiable',
            hint: 'Pour une date antérieure à la fin du préavis légal.',
            value: _amicable,
            onChanged: (value) => setState(() => _amicable = value),
          ),
        if (_amicable) ...[
          if (notice == null)
            ChipRow(
              children: [
                for (final who in NoticeGivenBy.values)
                  AppChoiceChip(
                    label: 'Demandée par ${who.label.toLowerCase()}',
                    selected: _requestedBy == who,
                    onSelected: () => setState(() => _requestedBy = who),
                  ),
              ],
            ),
          LeaseTextField(
            label: 'Motif',
            placeholder: 'Accord des deux parties',
            initial: _reason,
            maxLength: 255,
            errorText: fieldError('termination_reason'),
            onChanged: (text) => _reason = text,
          ),
        ],
      ],
    );
  }
}

class const LeaseRenewForm({super.key, required final LeaseView view})
    extends StatefulWidget {
  @override
  State<LeaseRenewForm> createState() => _LeaseRenewFormState();
}

class _LeaseRenewFormState()
    extends State<LeaseRenewForm>
    with ActionFormState<LeaseRenewForm> {
  String _months = '';
  final _inputs = TermAmountInputs();

  List<LeaseTerm> get _terms => [
    for (final term in widget.view.lease.revisableTerms)
      if (term.inForce) term,
  ];

  Future<void> _submit() async {
    final months = NumberInput.integer(_months);
    if (months == null || months < 1 || months > 120) {
      return fail('La durée doit être comprise entre 1 et 120 mois.');
    }
    final currency = widget.view.lease.currency;
    if (_inputs.invalidLabel(_terms, currency) case final label?) {
      return fail('Le montant de « $label » n’est pas valide.');
    }
    final changes = _inputs.changes(_terms, currency) ?? const [];
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.renew(durationMonths: months, changes: changes),
      'Bail renouvelé.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final end = widget.view.lease.summary.endDate;
    return FormPage(
      title: LeaseActionKind.renew.title,
      fallbackRoute: RouteName.agencyLeasesHome,
      submitLabel: 'Renouveler',
      busy: context.watch<LeaseViewModel>().busy,
      error: error,
      onSubmit: _submit,
      children: [
        InlineMessage(
          message: end == null
              ? 'Le renouvellement prolonge le bail à partir de son terme.'
              : 'Le bail est prolongé à partir du ${Formatters.dateLong(end)} (terme actuel).',
          tone: PillTone.info,
        ),
        LeaseTextField(
          label: 'Durée du renouvellement (mois)',
          placeholder: '36',
          initial: _months,
          keyboardType: TextInputType.number,
          errorText: fieldError('duration_months'),
          onChanged: (text) => _months = text,
        ),
        if (_terms.isNotEmpty) ...[
          const FormGroupTitle('Nouveaux montants (facultatif)'),
          TermAmountFields(
            terms: _terms,
            currency: widget.view.lease.currency,
            inputs: _inputs,
          ),
        ],
      ],
    );
  }
}
