import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/services/app_clock.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/thread.dart';
import '../models/thread_message.dart';
import '../viewmodels/thread_viewmodel.dart';
import 'message_actions_sheet.dart';
import 'message_bubble.dart';

/// Fil en ordre inversé : le plus récent est au bas, collé à la saisie ; les
/// notices et l'historique se trouvent en haut de la liste.
class const ThreadMessageList({
  super.key,
  required final ThreadViewModel viewModel,
  required final ThreadDetail detail,
}) extends StatelessWidget {
  static const redactionWindow = Duration(minutes: 15);

  @override
  Widget build(BuildContext context) {
    final clock = context.read<AppClock>();
    final now = clock.now();
    final messages = detail.messages;
    final rows = _rows(messages, now);
    return ListView.builder(
      reverse: true,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        PlancheLayout.screenInset,
        8,
        PlancheLayout.screenInset,
        8,
      ),
      itemCount: rows.length + 1,
      itemBuilder: (context, index) {
        if (index == rows.length) {
          return _Top(viewModel: viewModel, detail: detail);
        }
        final row = rows[rows.length - 1 - index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: switch (row) {
            _Day(:final label) => Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: PlancheColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  label,
                  style: PlancheText.t3.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            _Msg(:final message) => MessageBubble(
              message: message,
              read: _read(detail.summary, message),
              load: viewModel.downloadAttachment,
              onTap: message.mine && !message.redacted
                  ? () => _menu(context, message, now)
                  : null,
            ),
          },
        );
      },
    );
  }

  bool _read(ThreadSummary summary, ThreadMessage message) {
    final readAt = summary.counterpartReadAt;
    return readAt != null && !readAt.isBefore(message.sentAt);
  }

  bool _canRedact(ThreadSummary summary, ThreadMessage message, DateTime now) =>
      viewModel.scope.canWrite &&
      !summary.internal &&
      message.mine &&
      !message.redacted &&
      now.difference(message.sentAt) <= redactionWindow;

  Future<void> _menu(
    BuildContext context,
    ThreadMessage message,
    DateTime now,
  ) async {
    final action = await showMessageActions(
      context,
      canRedact: _canRedact(viewModel.state.dataOrNull!.summary, message, now),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case MessageAction.copy:
        await Clipboard.setData(ClipboardData(text: message.body));
        if (context.mounted) showPlancheToast(context, 'Texte copié');
      case MessageAction.redact:
        final confirmed = await confirmAction(
          context,
          title: 'Retirer le message ?',
          message: 'Le texte ne sera plus lisible dans la conversation. Cette action est définitive.',
          confirmLabel: 'Oui, retirer',
          keepLabel: 'Conserver',
        );
        if (!confirmed || !context.mounted) return;
        await viewModel.redact(message);
        if (!context.mounted) return;
        final failure = viewModel.actionError;
        showPlancheToast(
          context,
          failure ?? 'Message retiré de la conversation',
          warning: failure != null,
        );
    }
  }

  List<_Row> _rows(List<ThreadMessage> messages, DateTime now) {
    final rows = <_Row>[];
    DateTime? last;
    for (final message in messages) {
      final day = message.sentAt.toLocal();
      if (last == null ||
          last.year != day.year ||
          last.month != day.month ||
          last.day != day.day) {
        rows.add(_Day(_dayLabel(day, now)));
        last = day;
      }
      rows.add(_Msg(message));
    }
    return rows;
  }

  String _dayLabel(DateTime day, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(day.year, day.month, day.day);
    final gap = today.difference(that).inDays;
    if (gap == 0) return 'Aujourd’hui';
    if (gap == 1) return 'Hier';
    return Formatters.dateLong(that);
  }
}

sealed class const _Row();

final class const _Day(final String label) extends _Row {}

final class const _Msg(final ThreadMessage message) extends _Row {}

class const _Top({
  required final ThreadViewModel viewModel,
  required final ThreadDetail detail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = detail.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (detail.hasEarlier)
          Center(
            child: PlancheTextButton(
              label: viewModel.loadingEarlier
                  ? 'Chargement…'
                  : 'Afficher les messages précédents',
              onPressed: viewModel.loadingEarlier
                  ? null
                  : viewModel.loadEarlier,
            ),
          ),
        if (viewModel.scope.isStaff && summary.mutedUntil != null)
          PlancheNote(
            icon: PlancheIcons.exclamationmarkCircle,
            tone: PlancheTone.warning,
            text: _mutedText(summary),
          ),
        if (viewModel.pollNotice case final notice?)
          PlancheNote(
            icon: PlancheIcons.exclamationmarkCircle,
            tone: PlancheTone.warning,
            text: 'Actualisation automatique en pause. $notice',
          ),
        if (viewModel.actionError case final error?)
          PlancheNote(
            icon: PlancheIcons.exclamationmarkCircle,
            tone: PlancheTone.danger,
            text: error,
          ),
      ],
    );
  }

  String _mutedText(ThreadSummary summary) {
    final until = Formatters.dateLong(summary.mutedUntil!.toLocal());
    final reason = summary.mutedReason;
    return 'Contrepartie restreinte jusqu’au $until : elle peut lire, sans ouvrir de fil ni répondre.${reason == null ? '' : ' Motif : $reason'}';
  }
}
