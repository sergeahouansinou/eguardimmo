import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../forms/select_field.dart';
import '../../../models/intervention_commands.dart';
import '../../../models/intervention_parts.dart';

typedef ProofUpload =
    Future<({InterventionFile? file, String? error})> Function();

/// Décision du mandant reçue hors application : la pièce écrite est choisie
/// parmi celles déjà déposées, ou déposée ici même.
class const DecisionSheet({
  super.key,
  required final InterventionApproval approval,
  required final List<InterventionFile> proofs,
  required final ProofUpload onUpload,
}) extends StatefulWidget {
  @override
  State<DecisionSheet> createState() => _DecisionSheetState();
}

class _DecisionSheetState() extends State<DecisionSheet> {
  final _comment = TextEditingController();
  late final List<InterventionFile> _proofs = [...widget.proofs];
  ApprovalDecision _decision = ApprovalDecision.accept;
  InterventionFile? _proof;
  String? _error;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _proof = _proofs.firstOrNull;
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  String _proofLabel(InterventionFile file) {
    final base = file.name ?? 'Pièce';
    final date = file.createdAt;
    return date == null
        ? base
        : '$base · ${Formatters.dateLong(date.toLocal())}';
  }

  Future<void> _upload() async {
    setState(() => _uploading = true);
    final outcome = await widget.onUpload();
    if (!mounted) return;
    setState(() {
      _uploading = false;
      _error = outcome.error;
      if (outcome.file case final file?) {
        _proofs.add(file);
        _proof = file;
      }
    });
  }

  void _submit() {
    final proof = _proof;
    if (proof == null) {
      setState(
        () => _error = 'Ajoutez la pièce écrite du propriétaire (courrier, e-mail, PDF ou photo).',
      );
      return;
    }
    Navigator.of(context).pop(
      DecisionCommand(
        approvalId: widget.approval.id,
        decision: _decision,
        proofFileId: proof.id,
        comment: _comment.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FormSheet(
      title: 'Décision du propriétaire',
      error: _error,
      onSubmit: _submit,
      children: [
        Text(
          'Montant soumis : ${widget.approval.amount.text}',
          style: theme.textTheme.bodyLarge,
        ),
        SelectField<ApprovalDecision>(
          label: 'Décision',
          value: _decision,
          options: [
            for (final decision in ApprovalDecision.values)
              SelectOption(value: decision, label: decision.label),
          ],
          onChanged: (decision) =>
              setState(() => _decision = decision ?? _decision),
        ),
        if (_proofs.isEmpty)
          Text(
            'Pièce écrite du propriétaire',
            style: theme.textTheme.labelLarge,
          )
        else
          SelectField<InterventionFile>(
            label: 'Pièce écrite du propriétaire',
            value: _proof,
            options: [
              for (final file in _proofs)
                SelectOption(value: file, label: _proofLabel(file)),
            ],
            onChanged: (file) => setState(() => _proof = file),
          ),
        AppButton(
          label: 'Déposer une pièce',
          style: AppButtonStyle.outline,
          expanded: true,
          loading: _uploading,
          onPressed: _upload,
        ),
        AppTextField(
          label: 'Commentaire (facultatif)',
          placeholder: 'Ex. : accord reçu par courrier',
          controller: _comment,
          maxLines: 2,
          maxLength: 500,
        ),
      ],
    );
  }
}
