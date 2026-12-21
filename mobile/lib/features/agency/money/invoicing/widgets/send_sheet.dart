import 'package:flutter/material.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../viewmodels/invoice_detail_viewmodel.dart';

/// Envoi du PDF figé par e-mail : le serveur écrit à l'adresse principale du
/// destinataire, sans message libre. Les refus (adresse absente, limite de
/// débit) restent affichés dans la feuille.
Future<bool> showSendSheet(
  BuildContext context, {
  required InvoiceFile file,
  required Future<WriteResult> Function() submit,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (_) => _SendSheet(file: file, submit: submit),
    ) ??
    false;

class const _SendSheet({
  required final InvoiceFile file,
  required final Future<WriteResult> Function() submit,
}) extends StatefulWidget {
  @override
  State<_SendSheet> createState() => _SendSheetState();
}

class _SendSheetState() extends State<_SendSheet> {
  String? _error;
  bool _busy = false;

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
      case WriteIgnored():
        setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.file.invoice;
    final recipient = widget.file.recipient;
    final email = recipient?.email;
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          invoice.sentAt == null ? 'Envoyer par e-mail' : 'Renvoyer par e-mail',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          email == null
              ? '${invoice.title} ne peut pas partir : '
                    '${recipient?.name ?? 'ce destinataire'} n’a pas d’adresse '
                    'e-mail principale. Ajoutez-en une à sa fiche, puis '
                    'revenez ici.'
              : '${invoice.title} de ${invoice.totalGross.text} sera envoyée '
                    'à ${recipient!.name} ($email), avec son PDF tel qu’émis.',
          style: theme.textTheme.bodyLarge,
        ),
        if (invoice.sentAt != null) ...[
          const SizedBox(height: AppSpacing.sm),
          const InlineMessage(
            message:
                'Cette pièce a déjà été envoyée : un nouvel envoi renvoie le '
                'même document.',
            tone: PillTone.info,
          ),
        ],
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Envoyer',
          expanded: true,
          loading: _busy,
          onPressed: email == null ? null : _send,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Annuler',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
