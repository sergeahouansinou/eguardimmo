import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/state/list_page.dart';
import '../../../core/widgets/active_polling.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/messaging_scope.dart';
import '../models/thread.dart';
import '../services/threads_service.dart';
import '../viewmodels/thread_list_viewmodel.dart';
import 'conversation_actions_sheet.dart';
import 'conversation_row.dart';
import 'inbox_toolbar.dart';
import 'new_conversation_sheet.dart';
import 'support_entry_card.dart';

/// Maquette 37 : boîte de conversations du profil actif. Elle sert l'onglet
/// Messages comme la page ouverte depuis le menu de l'agence.
class const InboxView({
  super.key,
  final String fallbackRoute = RouteName.account,
}) extends StatelessWidget {
  void _back(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      RouterManager.go(navigator, fallbackRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ThreadListViewModel>();
    final scope = viewModel.scope;
    return ActivePolling(
      onActiveChanged: viewModel.setActive,
      child: PlancheScaffold(
        title: 'Messages',
        onBack: () => _back(context),
        actions: [
          if (scope != null && scope.canCompose)
            PlancheIconButton(
              icon: PlancheIcons.plus,
              label: 'Nouvelle conversation',
              onPressed: () => openNewConversation(
                context,
                scope: scope,
                kind: scope.isStaff ? viewModel.kind : null,
              ),
            )
          else
            const SizedBox(width: 44),
        ],
        body: scope == null
            ? const _NoInbox()
            : _Content(viewModel: viewModel, scope: scope),
      ),
    );
  }
}

class const _NoInbox() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        PlancheLayout.edge,
        30,
        PlancheLayout.edge,
        16,
      ),
      children: const [
        PlancheEmpty(
          icon: PlancheIcons.bubbleLeftFill,
          title: 'Aucune conversation',
          message: 'Les conversations avec une agence sont ouvertes aux locataires, aux propriétaires et aux agences. Choisissez l’un de ces profils pour les consulter.',
        ),
        SizedBox(height: 16),
        SupportEntryCard(),
      ],
    );
  }
}

class const _Content({
  required final ThreadListViewModel viewModel,
  required final MessagingScope scope,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InboxToolbar(
          key: ValueKey(scope.key),
          viewModel: viewModel,
          scope: scope,
        ),
        if (!scope.canWrite)
          const Padding(
            padding: EdgeInsets.fromLTRB(
              PlancheLayout.edge,
              8,
              PlancheLayout.edge,
              0,
            ),
            child: PlancheNote(
              icon: PlancheIcons.infoCircle,
              text: 'Sur mobile, vos conversations avec l’agence sont en lecture seule. Pour écrire, utilisez le site eGuardImmo.',
            ),
          ),
        if (viewModel.pollNotice case final notice?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PlancheLayout.edge,
              8,
              PlancheLayout.edge,
              0,
            ),
            child: PlancheNote(
              icon: PlancheIcons.exclamationmarkCircle,
              tone: PlancheTone.warning,
              text: 'Actualisation automatique en pause. $notice',
            ),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: PlancheLoadBody<ListPage<ThreadSummary>>(
            state: viewModel.state,
            onRetry: viewModel.load,
            isEmpty: (page) => page.items.isEmpty,
            emptyBuilder: (context) =>
                _Empty(viewModel: viewModel, scope: scope),
            builder: (context, page) =>
                _List(viewModel: viewModel, scope: scope, page: page),
          ),
        ),
      ],
    );
  }
}

class const _Empty({
  required final ThreadListViewModel viewModel,
  required final MessagingScope scope,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        PlancheLayout.edge,
        22,
        PlancheLayout.edge,
        PlancheScaffold.bottomSpace(context, hasDock: false),
      ),
      children: [
        PlancheEmpty(
          icon: PlancheIcons.of(0xf8bc),
          title: 'Aucune conversation',
          message: viewModel.searching
              ? 'Aucune conversation ne correspond à « ${viewModel.search} ».'
              : viewModel.filter == ThreadFilter.all
              ? 'Vos conversations apparaîtront ici.'
              : 'Aucun message ne correspond à ce filtre.',
        ),
        if (scope.canCompose)
          Center(
            child: PlancheTextButton(
              label: 'Nouvelle conversation',
              onPressed: () => openNewConversation(
                context,
                scope: scope,
                kind: scope.isStaff ? viewModel.kind : null,
              ),
            ),
          ),
        const SizedBox(height: 12),
        const SupportEntryCard(),
      ],
    );
  }
}

class const _List({
  required final ThreadListViewModel viewModel,
  required final MessagingScope scope,
  required final ListPage<ThreadSummary> page,
}) extends StatelessWidget {
  String _name(ThreadSummary thread) =>
      thread.counterpartName ??
      (viewModel.kind == ThreadKind.internal
          ? 'Équipe'
          : scope.isStaff
          ? 'Contact'
          : 'Agence');

  void _open(BuildContext context, ThreadSummary thread) =>
      Navigator.pushNamed<Object?>(
        context,
        RouteName.conversation,
        arguments: ResourceArgs(thread.id),
      );

  Future<void> _actions(BuildContext context, ThreadSummary thread) async {
    final action = await showConversationActions(
      context,
      thread: thread,
      name: _name(thread),
      canMarkRead: scope.canMarkRead,
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case ConversationAction.open:
        _open(context, thread);
      case ConversationAction.toggleRead:
        await _update(
          context,
          viewModel.updateState(thread, read: thread.unread),
          thread.unread
              ? 'Conversation marquée comme lue'
              : 'Conversation marquée comme non lue',
        );
      case ConversationAction.toggleArchive:
        await _update(
          context,
          viewModel.updateState(thread, archived: !thread.archived),
          thread.archived
              ? 'Conversation désarchivée'
              : 'Conversation archivée',
        );
    }
  }

  Future<void> _update(
    BuildContext context,
    Future<String?> change,
    String done,
  ) async {
    final failure = await change;
    if (!context.mounted) return;
    showPlancheToast(context, failure ?? done, warning: failure != null);
  }

  @override
  Widget build(BuildContext context) {
    final now = context.read<AppClock>().now();
    final footer = page.hasMore || viewModel.loadMoreError != null;
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          PlancheLayout.edge,
          0,
          PlancheLayout.edge,
          PlancheScaffold.bottomSpace(context, hasDock: false),
        ),
        children: [
          PlancheList(
            children: [
              for (final thread in page.items)
                ConversationRow(
                  key: ValueKey(thread.id),
                  thread: thread,
                  name: _name(thread),
                  now: now,
                  onOpen: () => _open(context, thread),
                  onActions: () => _actions(context, thread),
                ),
            ],
          ),
          if (footer)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                spacing: 8,
                children: [
                  if (viewModel.loadMoreError case final error?)
                    PlancheNote(
                      text: error,
                      icon: PlancheIcons.exclamationmarkCircle,
                      tone: PlancheTone.danger,
                    ),
                  if (page.hasMore)
                    PlancheTextButton(
                      label: viewModel.loadingMore
                          ? 'Chargement…'
                          : 'Afficher plus',
                      onPressed: viewModel.loadingMore
                          ? null
                          : viewModel.loadMore,
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          const SupportEntryCard(),
        ],
      ),
    );
  }
}
