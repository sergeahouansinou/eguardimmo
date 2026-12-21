import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../models/agency_intervention.dart';
import '../../../models/intervention_commands.dart';
import '../../../models/intervention_detail.dart';
import 'date_field.dart';

class const EngageSheet({super.key, required final InterventionDetail detail})
    extends StatefulWidget {
  @override
  State<EngageSheet> createState() => _EngageSheetState();
}

class _EngageSheetState() extends State<EngageSheet> {
  final _reason = TextEditingController();
  EngageBasis _basis = EngageBasis.underCeiling;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason.text.trim();
    if (_basis == EngageBasis.emergency && reason.isEmpty) {
      setState(() => _error = 'Indiquez le motif de l’urgence.');
      return;
    }
    Navigator.of(context).pop(
      EngageCommand(
        basis: _basis,
        reason: _basis == EngageBasis.emergency ? reason : '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final emergency = _basis == EngageBasis.emergency;
    return FormSheet(
      title: 'Engager les travaux',
      error: _error,
      onSubmit: _submit,
      children: [
        const InlineMessage(
          message: 'Les travaux démarrent sans devis à accepter. Le serveur vérifie le plafond du mandat ou le caractère urgent.',
          tone: PillTone.info,
        ),
        ChoiceWrap(
          children: [
            for (final basis in EngageBasis.values)
              AppChoiceChip(
                label: basis.label,
                selected: basis == _basis,
                onSelected: () => setState(() {
                  _basis = basis;
                  _error = null;
                }),
              ),
          ],
        ),
        if (!emergency)
          Text(
            detail.ceiling == null
                ? 'Aucun plafond n’est posé : qualifiez d’abord avec un mandat.'
                : 'Plafond du mandat : ${detail.ceiling!.text}. Montant engagé retenu : ${(detail.committed.isZero ? detail.summary.estimatedAmount : detail.committed)?.text ?? 'aucun'}.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (emergency) ...[
          if (detail.priority != InterventionPriority.urgent)
            const InlineMessage(
              message: 'L’urgence exige que la priorité ait été posée « Urgente » à la qualification.',
              tone: PillTone.warning,
            ),
          AppTextField(
            label: 'Motif de l’urgence',
            placeholder: 'Ex. : fuite active, risque de dégât des eaux',
            controller: _reason,
            maxLines: 3,
            maxLength: 500,
          ),
        ],
      ],
    );
  }
}

class const CompleteSheet({super.key, required final InterventionDetail detail})
    extends StatefulWidget {
  @override
  State<CompleteSheet> createState() => _CompleteSheetState();
}

class _CompleteSheetState() extends State<CompleteSheet> {
  final _note = TextEditingController();
  DateTime _date = dayOf(DateTime.now());
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final note = _note.text.trim();
    if (note.length < 3 || note.length > 1000) {
      setState(
        () => _error = 'Décrivez les travaux réalisés (3 à 1 000 caractères).',
      );
      return;
    }
    Navigator.of(context).pop(CompleteCommand(completedOn: _date, note: note));
  }

  @override
  Widget build(BuildContext context) {
    final today = dayOf(DateTime.now());
    final first = widget.detail.summary.reportedOn;
    return FormSheet(
      title: 'Terminer l’intervention',
      error: _error,
      onSubmit: _submit,
      children: [
        DateField(
          label: 'Date de fin des travaux',
          value: _date,
          firstDate: first.isAfter(today) ? today : first,
          lastDate: today,
          onChanged: (date) => setState(() => _date = date ?? _date),
        ),
        AppTextField(
          label: 'Note de fin de travaux',
          placeholder: 'Ex. : siphon remplacé, fuite réparée',
          controller: _note,
          maxLines: 4,
          maxLength: 1000,
        ),
      ],
    );
  }
}

class const CloseSheet({super.key, required final InterventionDetail detail})
    extends StatefulWidget {
  @override
  State<CloseSheet> createState() => _CloseSheetState();
}

class _CloseSheetState() extends State<CloseSheet> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason.text.trim();
    if (!widget.detail.hasLiveInvoice && reason.isEmpty) {
      setState(() => _error = 'Indiquez pourquoi il n’y a pas de facture.');
      return;
    }
    Navigator.of(context).pop(
      CloseCommand(noInvoiceReason: widget.detail.hasLiveInvoice ? '' : reason),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoiced = widget.detail.hasLiveInvoice;
    return FormSheet(
      title: 'Clôturer l’intervention',
      error: _error,
      onSubmit: _submit,
      children: [
        if (invoiced)
          const Text(
            'Une facture est enregistrée : toutes les factures doivent être imputées avant la clôture.',
          )
        else ...[
          const InlineMessage(
            message: 'Aucune facture n’est enregistrée : un motif est requis.',
            tone: PillTone.warning,
          ),
          AppTextField(
            label: 'Motif de clôture sans facture',
            placeholder: 'Ex. : travaux réalisés par le propriétaire',
            controller: _reason,
            maxLines: 2,
            maxLength: 300,
          ),
        ],
      ],
    );
  }
}
