import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/router_manager.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/state/idempotent_writes.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../models/app_notification.dart';
import '../models/notification_groups.dart';
import '../notification_links.dart';
import '../viewmodels/notifications_viewmodel.dart';
import '../viewmodels/unread_count_viewmodel.dart';
import '../widgets/notification_detail_sheet.dart';
import '../widgets/notification_row.dart';
import '../widgets/notification_unread_bar.dart';

/// Maquette 39 : « Notifications ».
class const NotificationsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Notifications',
      signedOutMessage: 'Connectez-vous pour consulter vos notifications.',
      builder: (context, _) => const _Content(),
    );
  }
}

void _report(BuildContext context, WriteResult result) {
  if (result case WriteRefused(:final message)) {
    showPlancheToast(context, message, warning: true);
  }
}

class const _Content() extends StatelessWidget {
  Future<void> _readAll(BuildContext context) async {
    final viewModel = context.read<NotificationsViewModel>();
    final unread = context.read<UnreadCountViewModel>();
    final result = await viewModel.markAllRead();
    if (!context.mounted) return;
    unread.load().ignore();
    if (result is WriteDone) {
      showPlancheToast(context, 'Toutes les notifications sont lues');
    } else {
      _report(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NotificationsViewModel>();
    final serverUnread = context.watch<UnreadCountViewModel>().state.dataOrNull;
    final items = viewModel.state.dataOrNull ?? const <AppNotification>[];
    final loadedUnread = items.where((item) => item.unread).length;
    final unread = serverUnread ?? loadedUnread;
    return PlancheScaffold(
      title: 'Notifications',
      actions: [
        PlancheTextButton(
          label: 'Tout lire',
          underline: false,
          onPressed: unread == 0 ? null : () => _readAll(context),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlancheLayout.screenInset,
            ),
            child: NotificationUnreadBar(
              unread: unread,
              unreadOnly: viewModel.unreadOnly,
              onFilter: viewModel.showUnreadOnly,
            ),
          ),
          Expanded(
            child: PlancheLoadBody<List<AppNotification>>(
              state: viewModel.state,
              onRetry: viewModel.load,
              isEmpty: (items) => items.isEmpty,
              emptyBuilder: (context) => Padding(
                padding: const EdgeInsets.only(top: 30),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: PlancheEmpty(
                    icon: PlancheIcons.bellSlash,
                    title: viewModel.unreadOnly
                        ? 'Aucune notification non lue'
                        : 'Aucune notification',
                    message: 'Les nouvelles alertes apparaîtront ici.',
                  ),
                ),
              ),
              builder: (context, items) =>
                  _List(viewModel: viewModel, items: items),
            ),
          ),
        ],
      ),
    );
  }
}

class const _List({
  required final NotificationsViewModel viewModel,
  required final List<AppNotification> items,
}) extends StatelessWidget {
  Future<void> _open(BuildContext context, AppNotification item) async {
    final unread = context.read<UnreadCountViewModel>();
    final navigator = Navigator.of(context);
    final target = NotificationLinks.resolve(item.href);
    final result = await viewModel.markRead(item);
    if (!context.mounted) return;
    _report(context, result);
    unread.load().ignore();
    final chosen = await showNotificationDetail(context, item, target: target);
    if (chosen == null || !navigator.mounted) return;
    RouterManager.go(navigator, chosen.name, arguments: chosen.arguments);
  }

  @override
  Widget build(BuildContext context) {
    final now = context.read<AppClock>().now();
    final rows = NotificationGroups.of(items, now);
    final footer = viewModel.hasMore || viewModel.actionError != null;
    return RefreshIndicator(
      onRefresh: () async {
        await viewModel.load();
        if (context.mounted) await context.read<UnreadCountViewModel>().load();
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          PlancheLayout.screenInset,
          0,
          PlancheLayout.screenInset,
          PlancheScaffold.bottomSpace(context, hasDock: false),
        ),
        itemCount: rows.length + (footer ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == rows.length) return _Footer(viewModel: viewModel);
          return switch (rows[index]) {
            NotificationHeading(:final label) => Semantics(
              header: true,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                child: Text(
                  label,
                  style: PlancheText.t3.copyWith(
                    height: 16 / 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            NotificationEntry(:final notification) => NotificationRow(
              notification: notification,
              now: now,
              onOpen: () => _open(context, notification),
            ),
          };
        },
      ),
    );
  }
}

class const _Footer({required final NotificationsViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        spacing: 8,
        children: [
          if (viewModel.actionError case final error?)
            PlancheNote(
              text: error,
              icon: PlancheIcons.exclamationmarkCircle,
              tone: PlancheTone.danger,
            ),
          if (viewModel.hasMore)
            PlancheTextButton(
              label: viewModel.loadingMore ? 'Chargement…' : 'Afficher plus',
              onPressed: viewModel.loadingMore ? null : viewModel.loadMore,
            ),
        ],
      ),
    );
  }
}
