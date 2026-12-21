import 'package:flutter/material.dart';

import '../../../../../core/utils/amount_input.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../models/agency_intervention.dart';
import '../../../models/intervention_detail.dart';
import '../../../viewmodels/agency_intervention_viewmodel.dart';
import '../models/intervention_changes.dart';
import '../viewmodels/form_submission.dart';
import '../widgets/date_field.dart';
import '../widgets/detail_form_page.dart';

class const InterventionEditScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DetailFormPage(
    title: 'Modifier l’intervention',
    builder: (context, detail, viewModel) =>
        _EditForm(detail: detail, viewModel: viewModel),
  );
}

class const _EditForm({
  required final InterventionDetail detail,
  required final AgencyInterventionViewModel viewModel,
}) extends StatefulWidget {
  @override
  State<_EditForm> createState() => _EditFormState();
}

class _EditFormState() extends State<_EditForm> with FormSubmission<_EditForm> {
  late final _title = TextEditingController(text: widget.detail.summary.title);
  late final _description = TextEditingController(
    text: widget.detail.description,
  );
  late final _room = TextEditingController(text: widget.detail.room ?? '');
  late final _availability = TextEditingController(
    text: widget.detail.availability ?? '',
  );
  late final _estimate = TextEditingController(
    text: widget.detail.summary.estimatedAmount == null
        ? ''
        : AmountInput.editable(
            widget.detail.summary.estimatedAmount!.minor,
            widget.detail.currency,
          ),
  );
  late InterventionPriority _priority = widget.detail.priority;
  late Responsibility _responsibility = widget.detail.responsibility;
  late DateTime? _due = widget.detail.dueOn;
  String? _localError;

  bool get _estimable =>
      widget.detail.status == InterventionStatus.reported ||
      widget.detail.status == InterventionStatus.qualified;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _room.dispose();
    _availability.dispose();
    _estimate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final detail = widget.detail;
    final estimateText = _estimate.text.trim();
    final estimate = estimateText.isEmpty
        ? null
        : AmountInput.parseMinor(estimateText, detail.currency);
    if (estimateText.isNotEmpty && estimate == null) {
      setState(
        () => _localError =
            'Estimation invalide : saisissez un montant en ${detail.currency}.',
      );
      return;
    }
    final changes = InterventionChanges.between(
      detail,
      title: _title.text,
      description: _description.text,
      room: _room.text,
      availability: _availability.text,
      priority: _priority,
      responsibility: _responsibility,
      dueOn: _due,
      estimatedAmount: _estimable ? estimate : null,
    );
    final invalid = changes.invalid;
    if (invalid != null) {
      setState(() => _localError = invalid);
      return;
    }
    if (changes.isEmpty) {
      setState(() => _localError = 'Aucune modification à enregistrer.');
      return;
    }
    setState(() => _localError = null);
    final confirmed = await confirmAction(
      context,
      title: 'Enregistrer les modifications ?',
      message: changes.summary,
      confirmLabel: 'Confirmer les modifications',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    final done = await submit(
      () => widget.viewModel.update(changes.fields),
      'Intervention modifiée.',
    );
    if (done && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = widget.detail;
    final now = DateTime.now();
    final today = dayOf(now);
    final busy = widget.viewModel.busy;
    final error = _localError ?? formError;
    String? under(String key) => fieldError(key);
    Widget field(String key, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        child,
        if (under(key) case final message?)
          Text(message, style: TextStyle(color: theme.colorScheme.error)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(detail.summary.reference, style: theme.textTheme.bodySmall),
        field(
          'title',
          AppTextField(
            label: 'Titre',
            placeholder: 'Ex. : Fuite sous l’évier',
            controller: _title,
            maxLength: 160,
          ),
        ),
        field(
          'description',
          AppTextField(
            label: 'Description',
            placeholder: 'Décrivez le problème',
            controller: _description,
            maxLines: 4,
            maxLength: 2000,
          ),
        ),
        field(
          'room',
          AppTextField(
            label: 'Pièce (facultative)',
            placeholder: 'Ex. : Cuisine',
            controller: _room,
            maxLength: 80,
          ),
        ),
        field(
          'availability',
          AppTextField(
            label: 'Disponibilités du locataire (facultatif)',
            placeholder: 'Ex. : en semaine après 18 h',
            controller: _availability,
            maxLength: 300,
          ),
        ),
        if (detail.priority != InterventionPriority.urgent) ...[
          Text('Priorité', style: theme.textTheme.labelLarge),
          ChoiceWrap(
            children: [
              for (final priority in const [
                InterventionPriority.normal,
                InterventionPriority.low,
              ])
                AppChoiceChip(
                  label: priority.label,
                  selected: priority == _priority,
                  onSelected: () => setState(() => _priority = priority),
                ),
            ],
          ),
        ],
        Text('Responsabilité', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final responsibility in Responsibility.values)
              AppChoiceChip(
                label: responsibility.label,
                selected: responsibility == _responsibility,
                onSelected: () =>
                    setState(() => _responsibility = responsibility),
              ),
          ],
        ),
        field(
          'due_on',
          DateField(
            label: 'Échéance (facultative)',
            value: _due,
            firstDate: today,
            lastDate: DateTime(today.year + 5, today.month, today.day),
            clearable: true,
            onChanged: (date) => setState(() => _due = date),
          ),
        ),
        if (_estimable)
          field(
            'estimated_amount',
            AppTextField(
              label: 'Estimation en ${detail.currency} (facultative)',
              placeholder: 'Ex. : 150',
              controller: _estimate,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
        if (error != null) InlineMessage(message: error),
        for (final message in unplacedErrors(const {
          'title',
          'description',
          'room',
          'availability',
          'due_on',
          'estimated_amount',
        }))
          InlineMessage(message: message),
        AppButton(
          label: 'Enregistrer',
          expanded: true,
          loading: busy,
          onPressed: busy ? null : _save,
        ),
      ],
    );
  }
}
