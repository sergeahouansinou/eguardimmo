import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/state/idempotent_writes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/widgets/session_gate.dart';
import '../models/app_notification.dart';
import '../notification_links.dart';
import '../viewmodels/notifications_viewmodel.dart';
import '../viewmodels/unread_count_viewmodel.dart';
import '../widgets/notification_detail_sheet.dart';
import '../widgets/notification_tile.dart';

class const NotificationsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Notifications',
      fallbackRoute: RouteName.account,
      action: const _MarkAllRead(),
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour consulter vos notifications.',
        builder: (context, _) => const _Content(),
      ),
    );
  }
}

class const _MarkAllRead() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NotificationsViewModel>();
    final hasUnread =
        viewModel.state.dataOrNull?.any((item) => item.unread) ?? false;
    if (!hasUnread) return const SizedBox.shrink();
    return TextButton(
      onPressed: () async {
        final result = await viewModel.markAllRead();
        if (!context.mounted) return;
        _reportFailure(context, result);
        context.read<UnreadCountViewModel>().load().ignore();
      },
      child: const Text('Tout lire'),
    );
  }
}

void _reportFailure(BuildContext context, WriteResult result) {
  if (result case WriteRefused(:final message)) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class const _Content() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NotificationsViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenGutter,
            vertical: AppSpacing.sm,
          ),
          child: ChipRow(
            children: [
              AppChoiceChip(
                label: 'Toutes',
                selected: !viewModel.unreadOnly,
                onSelected: () => viewModel.showUnreadOnly(false),
              ),
              AppChoiceChip(
                label: 'Non lues',
                selected: viewModel.unreadOnly,
                onSelected: () => viewModel.showUnreadOnly(true),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await viewModel.load();
              if (context.mounted) {
                await context.read<UnreadCountViewModel>().load();
              }
            },
            child: AsyncBody<List<AppNotification>>(
              skeleton: SkeletonKind.list,
              state: viewModel.state,
              onRetry: viewModel.load,
              isEmpty: (items) => items.isEmpty,
              emptyTitle: 'Aucune notification',
              emptyMessage: viewModel.unreadOnly
                  ? 'Tout est lu.'
                  : 'Les alertes de votre activité apparaîtront ici.',
              builder: (context, items) =>
                  _List(viewModel: viewModel, items: items),
            ),
          ),
        ),
      ],
    );
  }
}

class const _List({
  required final NotificationsViewModel viewModel,
  required final List<AppNotification> items,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final now = context.read<AppClock>().now();
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      itemCount: items.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index == items.length) return _Footer(viewModel: viewModel);
        final item = items[index];
        return NotificationTile(
          notification: item,
          now: now,
          onOpen: () => _open(context, item),
        );
      },
    );
  }

  Future<void> _open(BuildContext context, AppNotification item) async {
    final navigator = Navigator.of(context);
    final unread = context.read<UnreadCountViewModel>();
    final result = await viewModel.markRead(item);
    if (!context.mounted) return;
    _reportFailure(context, result);
    unread.load().ignore();
    final target = NotificationLinks.resolve(item.href);
    if (target == null) {
      await showNotificationDetail(context, item);
      return;
    }
    RouterManager.go(navigator, target.name, arguments: target.arguments);
  }
}

class const _Footer({required final NotificationsViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!viewModel.hasMore && viewModel.actionError == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.actionError case final error?) ...[
          InlineMessage(message: error),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (viewModel.hasMore)
          AppButton(
            label: 'Afficher plus',
            style: AppButtonStyle.outline,
            loading: viewModel.loadingMore,
            onPressed: viewModel.loadMore,
          ),
      ],
    );
  }
}
