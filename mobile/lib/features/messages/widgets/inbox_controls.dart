import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/status_pill.dart';
import '../models/messaging_scope.dart';
import '../services/threads_service.dart';
import '../viewmodels/thread_list_viewmodel.dart';
import 'inbox_search_field.dart';

/// Recherche, types de fils (avec leurs non lus), filtre et ouverture d'un
/// nouveau fil, au-dessus de la liste.
class const InboxControls({
  super.key,
  required final ThreadListViewModel viewModel,
  required final MessagingScope scope,
}) extends StatelessWidget {
  static const _gutter = EdgeInsets.symmetric(
    horizontal: AppSpacing.screenGutter,
    vertical: AppSpacing.sm,
  );

  String _kindLabel(ThreadKind kind) {
    final count = viewModel.unread?.of(kind.wire) ?? 0;
    return count > 0 ? '${kind.label} ($count)' : kind.label;
  }

  @override
  Widget build(BuildContext context) {
    final unreadOnly = viewModel.filter == ThreadFilter.unread;
    final kinds = scope.inboxKinds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (scope.isStaff)
          Padding(
            padding: _gutter,
            child: InboxSearchField(
              key: ValueKey(scope.key),
              initial: viewModel.search,
              onSearch: viewModel.setSearch,
            ),
          ),
        if (kinds.length > 1)
          Padding(
            padding: _gutter,
            child: ChipRow(
              children: [
                for (final kind in kinds)
                  AppChoiceChip(
                    label: _kindLabel(kind),
                    selected: viewModel.kind == kind,
                    onSelected: () => viewModel.selectKind(kind),
                  ),
              ],
            ),
          ),
        if (!viewModel.searching)
          Padding(
            padding: _gutter,
            child: ChipRow(
              children: [
                AppChoiceChip(
                  label: 'Toutes',
                  selected: !unreadOnly,
                  onSelected: () => viewModel.selectFilter(ThreadFilter.all),
                ),
                AppChoiceChip(
                  label: 'Non lues',
                  selected: unreadOnly,
                  onSelected: () => viewModel.selectFilter(ThreadFilter.unread),
                ),
              ],
            ),
          ),
        if (scope.canCompose)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenGutter,
              vertical: AppSpacing.xs,
            ),
            child: AppButton(
              label: 'Nouveau message',
              expanded: true,
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.newConversation,
                arguments: scope.isStaff ? viewModel.kind : null,
              ),
            ),
          ),
        if (!scope.canWrite)
          const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.screenGutter,
              vertical: AppSpacing.xs,
            ),
            child: InlineMessage(
              tone: PillTone.info,
              message: 'Sur mobile, vos conversations avec l’agence sont en lecture seule. Pour écrire, utilisez le site eGuardImmo.',
            ),
          ),
        if (viewModel.pollNotice != null)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenGutter,
              vertical: AppSpacing.xs,
            ),
            child: InlineMessage(
              tone: PillTone.warning,
              message:
                  'Actualisation automatique en pause. ${viewModel.pollNotice}',
            ),
          ),
      ],
    );
  }
}
