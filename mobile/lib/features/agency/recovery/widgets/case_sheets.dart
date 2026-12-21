import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../models/recovery_enums.dart';

class const ActCommand({
  required final ActType type,
  required final DateTime performedOn,
  final String note = '',
  final String reference = '',
}) {
  String get day => Formatters.isoDate(performedOn);
}

class const StatusCommand({
  required final CaseStatus status,
  final String reason = '',
}) {}

String _hintFor(ActType type) => switch (type) {
  ActType.paymentPlan => 'Ex. : 3 mensualités de 300 € du 5 janvier au 5 mars',
  ActType.note => 'Ex. : promesse de paiement de 300 € avant le 5 janvier',
  ActType.formalNotice => 'Ex. : mise en demeure envoyée en recommandé',
  ActType.bailiffAction => 'Ex. : commandement de payer signifié',
  _ => 'Ex. : message laissé, rappel prévu mardi',
};

/// Diligence manuelle du dossier : appel, visite, plan d'apurement, mise en
/// demeure… Le serveur refuse une date future ou antérieure à l'ouverture.
class const ActSheet({super.key, required final DateTime today})
    extends StatefulWidget {
  @override
  State<ActSheet> createState() => _ActSheetState();
}

class _ActSheetState() extends State<ActSheet> {
  final _note = TextEditingController();
  final _reference = TextEditingController();
  ActType _type = ActType.call;
  late DateTime _day = widget.today;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: widget.today,
    );
    if (picked != null) setState(() => _day = picked);
  }

  void _submit() {
    final note = _note.text.trim();
    if (_type == ActType.note && note.isEmpty) {
      setState(() => _error = 'Une note doit contenir un texte.');
      return;
    }
    Navigator.of(context).pop(
      ActCommand(
        type: _type,
        performedOn: _day,
        note: note,
        reference: _reference.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      title: 'Ajouter une diligence',
      error: _error,
      submitLabel: 'Enregistrer',
      onSubmit: _submit,
      children: [
        ChoiceWrap(
          children: [
            for (final type in ActType.manualTypes)
              AppChoiceChip(
                label: type.label,
                selected: type == _type,
                onSelected: () => setState(() => _type = type),
              ),
          ],
        ),
        AppButton(
          label: 'Date : ${Formatters.dateLong(_day)}',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: _pickDate,
        ),
        AppTextField(
          label: 'Note',
          placeholder: _hintFor(_type),
          controller: _note,
          maxLines: 3,
          maxLength: 500,
        ),
        AppTextField(
          label: 'Référence (facultatif)',
          placeholder: 'Ex. : AR 1A 234 567 890 1',
          controller: _reference,
          maxLength: 120,
        ),
      ],
    );
  }
}

/// Changement d'état du dossier : seuls les passages autorisés par le
/// serveur sont proposés, et un dossier clos ou irrécouvrable ne bouge plus.
class const StatusSheet({super.key, required final CaseStatus current})
    extends StatefulWidget {
  @override
  State<StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState() extends State<StatusSheet> {
  final _reason = TextEditingController();
  late CaseStatus _status = widget.current.transitions.first;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String _explain(CaseStatus status) => switch (status) {
    CaseStatus.open => 'Reprendre la relance : le plan est abandonné.',
    CaseStatus.inPlan => 'Un échéancier a été convenu avec le locataire.',
    CaseStatus.closed => 'La dette est réglée ou le dossier est abandonné.',
    CaseStatus.uncollectible => 'Créance douteuse : le recouvrement amiable a échoué. Le dossier ne pourra plus être modifié.',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FormSheet(
      title: 'Changer l’état du dossier',
      submitLabel: 'Continuer',
      onSubmit: () =>
          Navigator.of(context)
              .pop(StatusCommand(status: _status, reason: _reason.text.trim())),
      children: [
        ChoiceWrap(
          children: [
            for (final status in widget.current.transitions)
              AppChoiceChip(
                label: status.label,
                selected: status == _status,
                onSelected: () => setState(() => _status = status),
              ),
          ],
        ),
        Text(_explain(_status), style: theme.textTheme.bodyMedium),
        AppTextField(
          label: 'Motif (facultatif)',
          placeholder: 'Ex. : solde reçu par virement le 12 janvier',
          controller: _reason,
          maxLines: 2,
          maxLength: 255,
        ),
      ],
    );
  }
}
