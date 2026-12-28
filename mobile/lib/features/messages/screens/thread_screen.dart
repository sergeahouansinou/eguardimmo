import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/active_polling.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../../core/widgets/skeleton.dart';
import '../models/thread.dart';
import '../viewmodels/thread_viewmodel.dart';
import '../widgets/mute_sheet.dart';
import '../widgets/thread_composer_area.dart';
import '../widgets/thread_message_list.dart';
import '../widgets/thread_subject_banner.dart';

/// Maquette 38 : une conversation. Le titre est le nom de la contrepartie.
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

  Future<void> _actions(BuildContext context, ThreadDetail detail) async {
    final viewModel = context.read<ThreadViewModel>();
    final closed = detail.summary.isClosed;
    final choice = await showPlancheSheet<_Action>(
      context,
      title: 'Actions',
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (viewModel.canRestrict)
            PlancheSheetOption(
              label: detail.summary.mutedUntil == null
                  ? 'Restreindre la contrepartie'
                  : 'Rétablir la contrepartie',
              icon: PlancheIcons.exclamationmarkCircle,
              onTap: () => Navigator.of(sheet).pop(_Action.mute),
            ),
          if (viewModel.scope.canCloseThread && !detail.summary.internal)
            PlancheSheetOption(
              label: closed
                  ? 'Rouvrir la conversation'
                  : 'Fermer la conversation',
              icon: closed ? PlancheIcons.of(0xf4c8) : PlancheIcons.lockFill,
              onTap: () => Navigator.of(sheet).pop(_Action.close),
            ),
          PlancheSheetOption(
            label: 'Fermer',
            icon: PlancheIcons.xmark,
            tone: PlancheTone.neutral,
            onTap: () => Navigator.of(sheet).pop(),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _Action.mute:
        await _toggleMute(context, detail.summary.mutedUntil);
      case _Action.close:
        await viewModel.setClosed(closed: !closed);
        if (!context.mounted) return;
        if (viewModel.actionError case final failure?) {
          showPlancheToast(context, failure, warning: true);
        }
    }
  }

  void _back(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      RouterManager.go(navigator, RouteName.messages);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ThreadViewModel>();
    final detail = viewModel.state.dataOrNull;
    final hasActions =
        detail != null &&
        (viewModel.canRestrict ||
            (viewModel.scope.canCloseThread && !detail.summary.internal));
    return ActivePolling(
      onActiveChanged: viewModel.setActive,
      child: PlancheScaffold(
        title:
            detail?.summary.counterpartName ??
            (viewModel.scope.isStaff ? 'Conversation' : 'Agence'),
        onBack: () => _back(context),
        actions: [
          if (hasActions)
            PlancheIconButton(
              icon: PlancheIcons.ellipsis,
              label: 'Actions de la conversation',
              onPressed: viewModel.closing
                  ? null
                  : () => _actions(context, detail),
            )
          else
            const SizedBox(width: 44),
        ],
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (detail != null) ThreadSubjectBanner(summary: detail.summary),
            Expanded(
              child: PlancheLoadBody<ThreadDetail>(
                state: viewModel.state,
                onRetry: viewModel.load,
                skeleton: SkeletonKind.thread,
                emptyBuilder: (_) => const SizedBox.shrink(),
                builder: (context, detail) =>
                    ThreadMessageList(viewModel: viewModel, detail: detail),
              ),
            ),
            if (detail != null)
              ThreadComposerArea(viewModel: viewModel, summary: detail.summary),
          ],
        ),
      ),
    );
  }
}

enum _Action() {
  mute,
  close,
}
