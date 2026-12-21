import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/app_clock.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/chat/attachment_chip.dart';
import '../../../core/widgets/chat/attachment_preview_sheet.dart';
import '../../../core/widgets/chat/chat_bubble.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/status_pill.dart';
import '../models/thread.dart';
import '../models/thread_message.dart';
import '../viewmodels/thread_viewmodel.dart';

/// Fil en ordre inversé : le plus récent est au bas, collé à la saisie, et
/// l'en-tête (objet, bouton d'historique) se trouve en haut de la liste.
class const ThreadMessages({
  super.key,
  required final ThreadViewModel viewModel,
  required final ThreadDetail detail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final messages = detail.messages;
    final lastMineId = messages.where((m) => m.mine).lastOrNull?.id;
    return ListView.builder(
      reverse: true,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      itemCount: messages.length + 1,
      itemBuilder: (context, index) {
        if (index == messages.length) {
          return _Header(viewModel: viewModel, detail: detail);
        }
        final message = messages[messages.length - 1 - index];
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: _Message(
            viewModel: viewModel,
            message: message,
            canRedact: _canRedact(context, detail.summary, message),
            footnote: message.id == lastMineId
                ? _receipt(detail.summary, message)
                : null,
          ),
        );
      },
    );
  }

  /// Retrait de son propre message dans les 15 minutes : l'affichage anticipe
  /// la règle, le serveur la tranche (409 `message_redaction_expired`).
  bool _canRedact(
    BuildContext context,
    ThreadSummary summary,
    ThreadMessage message,
  ) =>
      viewModel.scope.isStaff &&
      !summary.internal &&
      message.mine &&
      !message.redacted &&
      context.read<AppClock>().now().difference(message.sentAt) <=
          _redactionWindow;

  static const _redactionWindow = Duration(minutes: 15);

  String _receipt(ThreadSummary summary, ThreadMessage message) {
    final readAt = summary.counterpartReadAt;
    final read = readAt != null && !readAt.isBefore(message.sentAt);
    if (!read) return 'Envoyé';
    return viewModel.scope.isStaff ? 'Lu' : 'Lu par l’agence';
  }
}

class const _Message({
  required final ThreadViewModel viewModel,
  required final ThreadMessage message,
  required final bool canRedact,
  final String? footnote,
}) extends StatelessWidget {
  Future<void> _redact(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Retirer ce message ?',
      message: 'Le texte et les pièces jointes ne seront plus visibles pour personne. Cette action est définitive.',
      confirmLabel: 'Retirer le message',
      keepLabel: 'Conserver',
    );
    if (confirmed) await viewModel.redact(message);
  }

  @override
  Widget build(BuildContext context) {
    final bubble = _bubble(context);
    if (!canRedact) return bubble;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        bubble,
        AppButton(
          label: 'Retirer ce message',
          style: AppButtonStyle.ghost,
          loading: viewModel.redacting,
          onPressed: () => _redact(context),
        ),
      ],
    );
  }

  Widget _bubble(BuildContext context) {
    return ChatBubble(
      author: message.mine ? 'Vous' : message.authorName,
      body: message.redacted ? 'Message retiré.' : message.body,
      sentAt: message.sentAt,
      mine: message.mine,
      footnote: footnote,
      attachments: message.redacted
          ? const []
          : [
              for (final attachment in message.attachments)
                AttachmentChip(
                  name: attachment.name,
                  sizeBytes: attachment.sizeBytes,
                  mimeType: attachment.mimeType,
                  onOpen: () => showAttachmentPreview(
                    context,
                    name: attachment.name,
                    mimeType: attachment.mimeType,
                    sizeBytes: attachment.sizeBytes,
                    load: () => viewModel.downloadAttachment(attachment),
                  ),
                ),
            ],
    );
  }
}

class const _Header({
  required final ThreadViewModel viewModel,
  required final ThreadDetail detail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = detail.summary;
    final who = [
      summary.counterpartName ??
          (viewModel.scope.isStaff ? 'Contact' : 'Agence'),
      ?summary.reference,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(summary.subject, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            who,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          if (summary.isClosed) ...[
            const SizedBox(height: AppSpacing.sm),
            const StatusPill(label: 'Conversation fermée'),
          ],
          if (viewModel.scope.isStaff && summary.mutedUntil != null) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage(tone: PillTone.warning, message: _mutedText(summary)),
          ],
          if (viewModel.pollNotice != null) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage(
              tone: PillTone.warning,
              message:
                  'Actualisation automatique en pause. ${viewModel.pollNotice}',
            ),
          ],
          if (viewModel.actionError != null) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage(message: viewModel.actionError!),
          ],
          if (detail.hasEarlier) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Afficher les messages précédents',
              style: AppButtonStyle.outline,
              loading: viewModel.loadingEarlier,
              onPressed: viewModel.loadEarlier,
            ),
          ],
        ],
      ),
    );
  }
}

String _mutedText(ThreadSummary summary) {
  final until = Formatters.dateLong(summary.mutedUntil!.toLocal());
  final reason = summary.mutedReason;
  return 'Contrepartie restreinte jusqu’au $until : elle peut lire, sans ouvrir de fil ni répondre.${reason == null ? '' : ' Motif : $reason'}';
}
