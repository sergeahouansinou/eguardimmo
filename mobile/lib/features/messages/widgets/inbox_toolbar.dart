import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/messaging_scope.dart';
import '../services/threads_service.dart';
import '../viewmodels/thread_list_viewmodel.dart';

/// Types de fils (équipe), recherche et sélecteur de statut au-dessus de la
/// liste. La recherche part 400 ms après la frappe, ou à la validation.
class const InboxToolbar({
  super.key,
  required final ThreadListViewModel viewModel,
  required final MessagingScope scope,
}) extends StatefulWidget {
  static const searchDelay = Duration(milliseconds: 400);

  @override
  State<InboxToolbar> createState() => _InboxToolbarState();
}

class _InboxToolbarState() extends State<InboxToolbar> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.viewModel.search,
  );
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _typed(String value) {
    _debounce?.cancel();
    _debounce = Timer(InboxToolbar.searchDelay, () => _apply(value));
  }

  void _apply(String value) {
    _debounce?.cancel();
    unawaited(widget.viewModel.setSearch(value));
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final scope = widget.scope;
    final kinds = scope.inboxKinds;
    final staffSearch = scope.isStaff && viewModel.searching;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: PlancheLayout.screenInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (kinds.length > 1)
            Align(
              alignment: Alignment.centerLeft,
              child: PlancheStatusFilter<ThreadKind>(
                label: 'Type de conversation',
                height: 44,
                maxWidth: 220,
                selected: viewModel.kind ?? kinds.first,
                onSelected: viewModel.selectKind,
                options: [
                  for (final kind in kinds)
                    PlancheStatusOption(
                      value: kind,
                      label: (viewModel.unread?.of(kind.wire) ?? 0) > 0
                          ? '${kind.label} (${viewModel.unread?.of(kind.wire)})'
                          : kind.label,
                    ),
                ],
              ),
            ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: PlancheSearchField(
                  controller: _controller,
                  placeholder: 'Rechercher…',
                  label: 'Rechercher une conversation',
                  onChanged: _typed,
                  onSubmitted: _apply,
                ),
              ),
              if (!staffSearch)
                PlancheStatusFilter<ThreadFilter>(
                  label: 'Filtrer les conversations',
                  height: 44,
                  maxWidth: 140,
                  selected: viewModel.filter,
                  onSelected: viewModel.selectFilter,
                  options: [
                    for (final filter in ThreadFilter.values)
                      PlancheStatusOption(
                        value: filter,
                        label: filter.label,
                        count: filter == ThreadFilter.unread
                            ? _unreadCount(viewModel)
                            : null,
                      ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  int? _unreadCount(ThreadListViewModel viewModel) {
    final kind = viewModel.kind;
    final count = kind == null ? null : viewModel.unread?.of(kind.wire);
    return count == null || count == 0 ? null : count;
  }
}
