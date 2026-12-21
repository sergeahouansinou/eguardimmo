import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/widgets/active_polling.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../models/thread.dart';
import '../viewmodels/thread_viewmodel.dart';
import '../widgets/mute_sheet.dart';
import '../widgets/thread_composer_area.dart';
import '../widgets/thread_messages.dart';

class const ThreadScreen({super.key}) extends StatelessWidget {
  Future<void> _toggleMute(BuildContext context, DateTime? mutedUntil) {
    final viewModel = context.read<ThreadViewModel>();
    final restrict = mutedUntil == null;
    return showMuteSheet(
      context,
      restrict: restrict,
      submit: (sheetContext, days, reason) =>
          guardedWrite<bool>(sheetContext, () async {
            if (restrict) {
              await viewModel.restrictCounterpart(days: days, reason: reason);
            } else {
              await viewModel.restoreCounterpart();
            }
            return true;
          }, reauth: restrict),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ThreadViewModel>();
    final detail = viewModel.state.dataOrNull;
    final closed = detail?.summary.isClosed ?? false;
    return ActivePolling(
      onActiveChanged: viewModel.setActive,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Conversation'),
          actions: [
            if (detail != null && viewModel.canRestrict)
              IconButton(
                tooltip: detail.summary.mutedUntil == null
                    ? 'Restreindre la contrepartie'
                    : 'Rétablir la contrepartie',
                icon: Icon(
                  detail.summary.mutedUntil == null
                      ? Icons.block_rounded
                      : Icons.how_to_reg_outlined,
                ),
                onPressed: () =>
                    _toggleMute(context, detail.summary.mutedUntil),
              ),
            if (detail != null &&
                viewModel.scope.canCloseThread &&
                !detail.summary.internal)
              IconButton(
                tooltip: closed
                    ? 'Rouvrir la conversation'
                    : 'Fermer la conversation',
                icon: Icon(
                  closed ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                ),
                onPressed: viewModel.closing
                    ? null
                    : () => viewModel.setClosed(closed: !closed),
              ),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: AsyncBody<ThreadDetail>(
                  skeleton: SkeletonKind.thread,
                  state: viewModel.state,
                  onRetry: viewModel.load,
                  builder: (context, detail) =>
                      ThreadMessages(viewModel: viewModel, detail: detail),
                ),
              ),
              if (detail != null)
                ThreadComposerArea(
                  viewModel: viewModel,
                  summary: detail.summary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
