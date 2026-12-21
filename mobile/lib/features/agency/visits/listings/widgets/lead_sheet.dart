import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../viewmodels/guarded_writes.dart';
import '../models/lead.dart';
import '../viewmodels/leads_viewmodel.dart';

enum LeadAction() {
  plan,
  openVisit,
  openListing,
}

class const LeadOutcome({
  required final LeadAction action,
  required final Lead lead,
}) {}

Future<LeadOutcome?> showLeadSheet(
  BuildContext context, {
  required Lead lead,
  required LeadsViewModel viewModel,
}) => showAppSheet<LeadOutcome>(
  context,
  builder: (_) => _LeadSheet(lead: lead, viewModel: viewModel),
);

class const _LeadSheet({
  required final Lead lead,
  required final LeadsViewModel viewModel,
}) extends StatefulWidget {
  @override
  State<_LeadSheet> createState() => _LeadSheetState();
}

class _LeadSheetState() extends State<_LeadSheet> {
  late Lead _lead = widget.lead;
  String? _error;

  Future<void> _answer() async {
    setState(() => _error = null);
    final result = await widget.viewModel.answer(_lead);
    if (!mounted) return;
    switch (result) {
      case Saved<Lead>(:final value):
        setState(() => _lead = value);
      case SaveRefused<Lead>(:final message):
        setState(() => _error = message);
      case SaveIgnored<Lead>():
        break;
    }
  }

  void _close(LeadAction action) =>
      Navigator.of(context).pop(LeadOutcome(action: action, lead: _lead));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final busy = widget.viewModel.busy;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(_lead.listingName, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: AppSpacing.md),
            RuledFacts(
              children: [
                KeyValueRow(label: 'Demandeur', value: _lead.requesterName),
                KeyValueRow(
                  label: 'Créneau demandé',
                  value: _lead.requestedSlot,
                ),
                KeyValueRow(
                  label: 'Reçue le',
                  value: Formatters.dateTime(_lead.createdAt.toLocal()),
                ),
                KeyValueRow(
                  label: 'Statut',
                  value: _lead.status.label,
                  tone: _lead.isNew ? PillTone.warning : PillTone.neutral,
                ),
                if (_lead.answeredAt case final answered?)
                  KeyValueRow(
                    label: 'Répondue le',
                    value: Formatters.dateTime(answered.toLocal()),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Message', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            SelectableText(
              _lead.message?.trim().isNotEmpty ?? false
                  ? _lead.message!.trim()
                  : 'Aucun message.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: _lead.message == null ? p.textMuted : p.text,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_error case final message?) ...[
              InlineMessage(message: message),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_lead.eventId != null)
              AppButton(
                label: 'Voir la visite planifiée',
                expanded: true,
                onPressed: () => _close(LeadAction.openVisit),
              )
            else if (_lead.isNew)
              AppButton(
                label: 'Planifier une visite',
                expanded: true,
                onPressed: busy ? null : () => _close(LeadAction.plan),
              ),
            const SizedBox(height: AppSpacing.sm),
            ActionRow(
              alignment: WrapAlignment.center,
              children: [
                if (_lead.isNew)
                  AppButton(
                    label: 'Marquer comme répondu',
                    style: AppButtonStyle.ghost,
                    loading: busy,
                    onPressed: () => unawaited(_answer()),
                  ),
                AppButton(
                  label: 'Voir l’annonce',
                  style: AppButtonStyle.ghost,
                  onPressed: () => _close(LeadAction.openListing),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
