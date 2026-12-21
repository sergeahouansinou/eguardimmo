import 'package:flutter/material.dart';

import '../../../../core/display/display_bar.dart';
import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';

/// Liste à affichage modifiable dont la suite se charge à la demande
/// (« Afficher plus ») : recherche, filtres et tri portent sur ce qui est
/// déjà chargé, et l'écran le dit tant qu'il reste des pages.
class const PagedDisplayList<T>({
  super.key,
  required final ListDisplayController<T> controller,
  required final LoadState<List<T>> state,
  required final Future<void> Function() onRefresh,
  required final String emptyMessage,
  required final DisplayItemBuilder<T> itemBuilder,
  required final bool hasMore,
  required final bool loadingMore,
  required final VoidCallback onLoadMore,
  final String? loadMoreError,
  final String noMatchMessage = 'Aucun élément ne correspond à ces critères.',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final all = state.dataOrNull;
        final shown = all == null ? null : controller.apply(all);
        final filtering =
            controller.options.query.trim().isNotEmpty ||
            controller.options.filters.isNotEmpty;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (all != null && all.isNotEmpty)
              DisplayBar<T>(controller: controller),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: AsyncBody<List<T>>(
                  state: state,
                  onRetry: onRefresh,
                  isEmpty: (items) => items.isEmpty,
                  emptyMessage: emptyMessage,
                  skeleton: SkeletonKind.list,
                  builder: (context, items) => _Items<T>(
                    items: shown ?? const [],
                    mode: controller.options.mode,
                    itemBuilder: itemBuilder,
                    noMatchMessage: noMatchMessage,
                    note: filtering && hasMore
                        ? 'Recherche et filtres appliqués aux ${items.length} éléments chargés. Affichez la suite pour élargir.'
                        : null,
                    footer: hasMore
                        ? _MoreFooter(
                            loading: loadingMore,
                            error: loadMoreError,
                            onLoadMore: onLoadMore,
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class const _Items<T>({
  required final List<T> items,
  required final DisplayMode mode,
  required final DisplayItemBuilder<T> itemBuilder,
  required final String noMatchMessage,
  final String? note,
  final Widget? footer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cards = mode == DisplayMode.cards;
    final lead = note == null ? 0 : 1;
    final empty = items.isEmpty;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.md,
        AppSpacing.screenGutter,
        AppSpacing.screenGutter,
      ),
      itemCount: lead + (empty ? 1 : items.length) + (footer == null ? 0 : 1),
      itemBuilder: (context, index) {
        if (index < lead) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              note!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.palette.textMuted),
            ),
          );
        }
        final at = index - lead;
        if (empty && at == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(
              noMatchMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: context.palette.textMuted),
            ),
          );
        }
        if (at >= items.length) return footer!;
        final child = itemBuilder(context, items[at], mode);
        if (cards) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: at == items.length - 1 ? 0 : AppSpacing.md,
            ),
            child: child,
          );
        }
        return RuledItem(
          position: RuledPosition.of(at, items.length),
          child: child,
        );
      },
    );
  }
}

class const _MoreFooter({
  required final bool loading,
  required final VoidCallback onLoadMore,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.sm),
        ],
        AppButton(
          label: loading
              ? 'Chargement…'
              : (error == null ? 'Afficher plus' : 'Réessayer'),
          style: AppButtonStyle.outline,
          loading: loading,
          onPressed: onLoadMore,
        ),
      ],
    ),
  );
}
