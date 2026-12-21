import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/date_field.dart';
import '../../../forms/form_page.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../viewmodels/lease_viewmodel.dart';
import 'action_form_state.dart';
import 'attachment_field.dart';

class const SignLeaseForm({super.key, required final Lease lease})
    extends StatefulWidget {
  @override
  State<SignLeaseForm> createState() => _SignLeaseFormState();
}

class _SignLeaseFormState()
    extends State<SignLeaseForm>
    with ActionFormState<SignLeaseForm> {
  late DateTime? _date = dayOf(context.read<AppClock>().now());
  PickedAttachment? _file;

  Future<void> _submit() async {
    final date = _date;
    final today = dayOf(context.read<AppClock>().now());
    if (date == null) return fail('Indiquez la date de signature.');
    if (date.isAfter(today)) {
      return fail('La date de signature ne peut pas être dans le futur.');
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(() => viewModel.sign(date, file: _file?.bytes), 'Bail signé.');
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: LeaseActionKind.sign.title,
    fallbackRoute: RouteName.agencyLeasesHome,
    submitLabel: 'Signer le bail',
    busy: context.watch<LeaseViewModel>().busy,
    error: error,
    onSubmit: _submit,
    children: [
      const InlineMessage(
        message:
            'Une fois signé, le bail ne peut plus être annulé : seules la note, '
            'le mode de paiement et les champs personnalisés restent modifiables.',
        tone: PillTone.info,
      ),
      DateField(
        label: 'Date de signature',
        value: _date,
        lastDate: dayOf(context.read<AppClock>().now()),
        errorText: fieldError('signed_on'),
        onChanged: (date) => setState(() => _date = date),
      ),
      AttachmentField(
        title: 'Joindre le bail signé (facultatif)',
        value: _file,
        errorText: fieldError('signed_file_id'),
        onChanged: (file) => setState(() => _file = file),
      ),
    ],
  );
}

class const ConfirmLeaseForm({super.key, required final LeaseActionKind kind})
    extends StatefulWidget {
  @override
  State<ConfirmLeaseForm> createState() => _ConfirmLeaseFormState();
}

class _ConfirmLeaseFormState()
    extends State<ConfirmLeaseForm>
    with ActionFormState<ConfirmLeaseForm> {
  (String, String, String) get _texts => switch (widget.kind) {
    LeaseActionKind.cancel => (
      'Le brouillon sera annulé. Il restera consultable mais ne pourra plus être signé.',
      'Annuler le brouillon',
      'Brouillon annulé.',
    ),
    LeaseActionKind.archive => (
      'Le bail sera retiré des listes courantes. Vous pourrez le restaurer depuis le filtre « Archivés ».',
      'Archiver le bail',
      'Bail archivé.',
    ),
    _ => (
      'Le bail réapparaîtra dans les listes courantes.',
      'Restaurer le bail',
      'Bail restauré.',
    ),
  };

  Future<void> _submit() async {
    final viewModel = context.read<LeaseViewModel>();
    final kind = widget.kind;
    await send(
      () => switch (kind) {
        LeaseActionKind.cancel => viewModel.cancel(),
        LeaseActionKind.archive => viewModel.archive(),
        _ => viewModel.restore(),
      },
      _texts.$3,
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: widget.kind.title,
    fallbackRoute: RouteName.agencyLeasesHome,
    submitLabel: _texts.$2,
    busy: context.watch<LeaseViewModel>().busy,
    error: error,
    onSubmit: _submit,
    children: [InlineMessage(message: _texts.$1, tone: PillTone.info)],
  );
}

class const DuplicateLeaseForm({super.key, required final Lease lease})
    extends StatefulWidget {
  @override
  State<DuplicateLeaseForm> createState() => _DuplicateLeaseFormState();
}

class _DuplicateLeaseFormState()
    extends State<DuplicateLeaseForm>
    with ActionFormState<DuplicateLeaseForm> {
  DateTime? _date;

  Future<void> _submit() async {
    final date = _date;
    if (date == null) return fail('Indiquez la date de début du nouveau bail.');
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.duplicate(date),
      'Bail dupliqué en brouillon.',
      onDone: (navigator) async {
        final created = viewModel.createdId;
        if (created == null) {
          navigator.pop(true);
          return;
        }
        await navigator.pushReplacementNamed<Object?, Object?>(
          RouteName.agencyLease,
          arguments: ResourceArgs(created),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: LeaseActionKind.duplicate.title,
    fallbackRoute: RouteName.agencyLeasesHome,
    submitLabel: 'Dupliquer',
    busy: context.watch<LeaseViewModel>().busy,
    error: error,
    onSubmit: _submit,
    children: [
      const InlineMessage(
        message:
            'Un nouveau brouillon est créé avec les mêmes lots, parties et '
            'composantes. Le bail d’origine n’est pas modifié.',
        tone: PillTone.info,
      ),
      DateField(
        label: 'Date de début du nouveau bail',
        value: _date,
        errorText: fieldError('starts_on'),
        lastDate: DateTime(2100, 12, 31),
        onChanged: (date) => setState(() => _date = date),
      ),
    ],
  );
}
