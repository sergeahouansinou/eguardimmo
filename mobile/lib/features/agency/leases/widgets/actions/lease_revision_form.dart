import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/date_field.dart';
import '../../../forms/form_page.dart';
import '../../../forms/number_input.dart';
import '../../../forms/select_field.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../../viewmodels/lease_viewmodel.dart';
import '../form/lease_text_field.dart';
import 'action_form_state.dart';
import 'attachment_field.dart';
import 'term_amount_fields.dart';

class const LeaseRevisionForm({
  super.key,
  required final LeaseView view,
  required final LeaseActionKind kind,
}) extends StatefulWidget {
  @override
  State<LeaseRevisionForm> createState() => _LeaseRevisionFormState();
}

class _LeaseRevisionFormState()
    extends State<LeaseRevisionForm>
    with ActionFormState<LeaseRevisionForm> {
  late TermReason _reason = switch (widget.kind) {
    LeaseActionKind.amendment => TermReason.amendment,
    LeaseActionKind.correction => TermReason.correction,
    _ => TermReason.revision,
  };
  late final DateTime _today = dayOf(context.read<AppClock>().now());
  late DateTime? _effectiveOn = _today;
  final _inputs = TermAmountInputs();
  String _oldIndex = '';
  String _newIndex = '';
  String? _indexError;
  PickedAttachment? _file;

  List<LeaseTerm> get _terms => [
    for (final term in widget.view.lease.revisableTerms)
      if (term.inForce) term,
  ];

  String get _currency => widget.view.lease.currency;

  void _calculate() {
    final oldIndex = NumberInput.minor(_oldIndex, decimals: 2);
    final newIndex = NumberInput.minor(_newIndex, decimals: 2);
    if (oldIndex == null ||
        newIndex == null ||
        oldIndex <= 0 ||
        newIndex <= 0) {
      setState(
        () => _indexError = 'Saisissez les deux indices, par exemple 142,06.',
      );
      return;
    }
    setState(() {
      _indexError = null;
      for (final term in _terms.where((term) => term.indexed)) {
        final minor =
            (term.amount.minor * newIndex * 2 + oldIndex) ~/ (2 * oldIndex);
        _inputs.texts[term.id] = NumberInput.minorToText(
          minor,
          decimals: Formatters.decimalsFor(_currency),
        );
        _inputs.bumps[term.id] = (_inputs.bumps[term.id] ?? 0) + 1;
      }
    });
  }

  Future<void> _submit() async {
    final date = _effectiveOn;
    if (date == null) return fail('Indiquez la date d’effet.');
    if (_inputs.invalidLabel(_terms, _currency) case final label?) {
      return fail('Le montant de « $label » n’est pas valide.');
    }
    final changes = _inputs.changes(_terms, _currency) ?? const [];
    if (changes.isEmpty) {
      return fail(
        'Saisissez au moins un nouveau montant, différent de l’actuel.',
      );
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.revise(
        reason: _reason,
        effectiveOn: date,
        changes: changes,
        amendmentFile: _reason == TermReason.amendment ? _file?.bytes : null,
      ),
      'Loyer mis à jour.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final next = widget.view.nextRevisionOn;
    final early =
        _reason == TermReason.revision &&
        _effectiveOn != null &&
        _effectiveOn!.isBefore(next);
    final indexed = _terms.any((term) => term.indexed);
    return FormPage(
      title: widget.kind.title,
      fallbackRoute: RouteName.agencyLeasesHome,
      submitLabel: 'Enregistrer',
      busy: context.watch<LeaseViewModel>().busy,
      error: error,
      onSubmit: _submit,
      children: [
        SelectField<TermReason>(
          label: 'Motif du changement',
          options: [
            for (final reason in const [
              TermReason.revision,
              TermReason.amendment,
              TermReason.correction,
            ])
              SelectOption(value: reason, label: reason.label),
          ],
          value: _reason,
          onChanged: (reason) => setState(() => _reason = reason ?? _reason),
        ),
        DateField(
          label: 'Date d’effet',
          value: _effectiveOn,
          errorText: fieldError('effective_on'),
          lastDate: DateTime(2100, 12, 31),
          onChanged: (date) => setState(() => _effectiveOn = date),
        ),
        if (_reason == TermReason.revision)
          InlineMessage(
            message: early
                ? 'Une révision d’indice n’est possible qu’un an après le début ou la dernière révision, soit à partir du ${Formatters.dateLong(next)}. Le serveur peut refuser cette date.'
                : 'Prochaine révision possible à partir du ${Formatters.dateLong(next)}.',
            tone: early ? PillTone.warning : PillTone.info,
          ),
        if (_reason == TermReason.revision && indexed) ...[
          LeaseTextField(
            label: 'Ancien indice (facultatif)',
            placeholder: '142,06',
            initial: _oldIndex,
            keyboardType: decimalKeyboard,
            onChanged: (text) => _oldIndex = text,
          ),
          LeaseTextField(
            label: 'Nouvel indice (facultatif)',
            placeholder: '145,47',
            initial: _newIndex,
            keyboardType: decimalKeyboard,
            errorText: _indexError,
            onChanged: (text) => _newIndex = text,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _calculate,
              child: const Text('Calculer (indicatif)'),
            ),
          ),
        ],
        if (_terms.isEmpty)
          const InlineMessage(
            message: 'Aucune composante modifiable n’est en vigueur.',
            tone: PillTone.warning,
          )
        else
          TermAmountFields(terms: _terms, currency: _currency, inputs: _inputs),
        if (fieldError('changes') case final message?)
          InlineMessage(message: message),
        if (_reason == TermReason.amendment)
          AttachmentField(
            title: 'Joindre l’avenant signé (facultatif)',
            value: _file,
            onChanged: (file) => setState(() => _file = file),
          ),
      ],
    );
  }
}
