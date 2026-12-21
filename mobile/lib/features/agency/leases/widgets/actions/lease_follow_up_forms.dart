import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/date_field.dart';
import '../../../forms/form_page.dart';
import '../../../forms/select_field.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../../viewmodels/lease_follow_up_viewmodels.dart';
import '../../viewmodels/lease_viewmodel.dart';
import '../form/lease_text_field.dart';
import 'action_form_state.dart';
import 'attachment_field.dart';

class const AcknowledgeNoticeForm({super.key, required final String requestId})
    extends StatefulWidget {
  @override
  State<AcknowledgeNoticeForm> createState() => _AcknowledgeNoticeFormState();
}

class _AcknowledgeNoticeFormState()
    extends State<AcknowledgeNoticeForm>
    with ActionFormState<AcknowledgeNoticeForm> {
  late DateTime? _receivedOn = dayOf(context.read<AppClock>().now());

  Future<void> _submit() async {
    final date = _receivedOn;
    if (date == null) return fail('Indiquez la date de réception.');
    if (date.isAfter(dayOf(context.read<AppClock>().now()))) {
      return fail('La date de réception ne peut pas être dans le futur.');
    }
    final viewModel = context.read<LeaseFollowUpViewModel>();
    await send(
      () => viewModel.acknowledge(widget.requestId, date),
      'Réception accusée.',
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: LeaseActionKind.acknowledgeNotice.title,
    fallbackRoute: RouteName.agencyLeasesHome,
    submitLabel: 'Accuser réception',
    busy: context.watch<LeaseFollowUpViewModel>().busy,
    error: error,
    onSubmit: _submit,
    children: [
      const InlineMessage(
        message:
            'La date de réception fixe le point de départ du préavis ; la date '
            'de départ au plus tôt est recalculée.',
        tone: PillTone.info,
      ),
      DateField(
        label: 'Congé reçu le',
        value: _receivedOn,
        lastDate: dayOf(context.read<AppClock>().now()),
        errorText: fieldError('received_on'),
        onChanged: (date) => setState(() => _receivedOn = date),
      ),
    ],
  );
}

class const InsuranceDecisionForm({
  super.key,
  required final String submissionId,
  required final bool accept,
}) extends StatefulWidget {
  @override
  State<InsuranceDecisionForm> createState() => _InsuranceDecisionFormState();
}

class _InsuranceDecisionFormState()
    extends State<InsuranceDecisionForm>
    with ActionFormState<InsuranceDecisionForm> {
  InsuranceRejection? _reason;
  String _note = '';

  Future<void> _submit() async {
    final viewModel = context.read<LeaseFollowUpViewModel>();
    if (widget.accept) {
      return send(
        () => viewModel.accept(widget.submissionId),
        'Attestation acceptée.',
      );
    }
    final reason = _reason;
    if (reason == null) return fail('Choisissez le motif du refus.');
    final note = _note.trim();
    if (reason == InsuranceRejection.other && note.length < 3) {
      return fail('Précisez le motif du refus.');
    }
    await send(
      () => viewModel.reject(
        widget.submissionId,
        reason: reason,
        note: note.isEmpty ? null : note,
      ),
      'Attestation refusée.',
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: widget.accept
        ? LeaseActionKind.acceptInsurance.title
        : LeaseActionKind.rejectInsurance.title,
    fallbackRoute: RouteName.agencyLeasesHome,
    submitLabel: widget.accept ? 'Accepter' : 'Refuser',
    busy: context.watch<LeaseFollowUpViewModel>().busy,
    error: error,
    onSubmit: _submit,
    children: [
      if (widget.accept)
        const InlineMessage(
          message: 'L’attestation sera marquée comme acceptée et le locataire en sera informé.',
          tone: PillTone.info,
        )
      else ...[
        SelectField<InsuranceRejection>(
          label: 'Motif du refus',
          options: [
            for (final reason in InsuranceRejection.values)
              SelectOption(value: reason, label: reason.label),
          ],
          value: _reason,
          errorText: fieldError('reason'),
          onChanged: (value) => setState(() => _reason = value),
        ),
        LeaseTextField(
          label: 'Précision (facultatif)',
          placeholder: 'Le numéro de contrat est illisible',
          initial: _note,
          maxLines: 3,
          maxLength: 500,
          errorText: fieldError('note'),
          onChanged: (text) => _note = text,
        ),
      ],
    ],
  );
}

class const ShareDocumentForm({super.key, required final Lease lease})
    extends StatefulWidget {
  @override
  State<ShareDocumentForm> createState() => _ShareDocumentFormState();
}

class _ShareDocumentFormState()
    extends State<ShareDocumentForm>
    with ActionFormState<ShareDocumentForm> {
  DocumentKind _kind = DocumentKind.other;
  String? _partyId;
  PickedAttachment? _file;
  String? _fileError;

  Future<void> _submit() async {
    final file = _file;
    if (file == null) {
      setState(() => _fileError = 'Choisissez le fichier à partager.');
      return fail('Choisissez le fichier à partager.');
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.shareDocument(
        kind: _kind,
        file: file.bytes,
        partyId: _partyId,
      ),
      'Pièce partagée.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tenants = widget.lease.openTenants;
    return FormPage(
      title: LeaseActionKind.shareDocument.title,
      fallbackRoute: RouteName.agencyLeasesHome,
      submitLabel: 'Partager',
      busy: context.watch<LeaseViewModel>().busy,
      error: error,
      onSubmit: _submit,
      children: [
        SelectField<DocumentKind>(
          label: 'Type de pièce',
          options: [
            for (final kind in DocumentKind.values)
              SelectOption(value: kind, label: kind.label),
          ],
          value: _kind,
          errorText: fieldError('kind'),
          onChanged: (value) {
            if (value != null) setState(() => _kind = value);
          },
        ),
        SelectField<String>(
          label: 'Destinataire',
          placeholder: 'Tous les locataires',
          clearable: true,
          options: [
            for (final tenant in tenants)
              SelectOption(value: tenant.party.id, label: tenant.party.label),
          ],
          value: _partyId,
          errorText: fieldError('party_id'),
          onChanged: (value) => setState(() => _partyId = value),
        ),
        AttachmentField(
          title: 'Choisir le fichier',
          value: _file,
          errorText: _fileError ?? fieldError('stored_file_id'),
          onChanged: (file) => setState(() {
            _file = file;
            _fileError = null;
          }),
        ),
      ],
    );
  }
}
