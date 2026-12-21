import 'package:flutter/material.dart';

import '../../../../core/display/display_bar.dart';
import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';

class const DisplayGroup<T>({
  required final List<T> items,
  final String? title,
}) {}

class const PagedDisplayList<T>({
  super.key,
  required final ListDisplayController<T> controller,
  required final LoadState<List<T>> state,
  required final Future<void> Function() onRefresh,
  required final String emptyMessage,
  required final DisplayItemBuilder<T> itemBuilder,
  final List<DisplayGroup<T>> Function(
    List<T> shown,
    ListDisplayOptions options,
  )?
  grouper,
  final Widget? top,
  final Widget? footer,
  final String noMatchMessage = 'Aucun élément ne correspond à ces critères.',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final all = state.dataOrNull;
        final options = controller.options;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?top,
            if (all != null && all.isNotEmpty)
              DisplayBar<T>(
                controller: controller,
                shown: controller.apply(all).length,
                total: all.length,
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: AsyncBody<List<T>>(
                  state: state,
                  onRetry: onRefresh,
                  skeleton: SkeletonKind.list,
                  builder: (context, data) => _Body<T>(
                    shown: controller.apply(data),
                    loaded: data.length,
                    options: options,
                    emptyMessage: emptyMessage,
                    noMatchMessage: noMatchMessage,
                    itemBuilder: itemBuilder,
                    grouper: grouper,
                    footer: footer,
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

class const _Body<T>({
  required final List<T> shown,
  required final int loaded,
  required final ListDisplayOptions options,
  required final String emptyMessage,
  required final String noMatchMessage,
  required final DisplayItemBuilder<T> itemBuilder,
  required final List<DisplayGroup<T>> Function(
    List<T> shown,
    ListDisplayOptions options,
  )?
  grouper,
  required final Widget? footer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cards = options.mode == DisplayMode.cards;
    final groups =
        grouper?.call(shown, options) ?? [DisplayGroup<T>(items: shown)];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.md,
        AppSpacing.screenGutter,
        AppSpacing.screenGutter,
      ),
      children: [
        if (shown.isEmpty)
          SizedBox(
            height: 220,
            child: StateMessage(
              message: loaded == 0 ? emptyMessage : noMatchMessage,
            ),
          ),
        for (final group in groups) ...[
          if (group.title case final title?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: SectionLabel(title: title),
            ),
          for (var i = 0; i < group.items.length; i++)
            cards
                ? Padding(
                    padding: EdgeInsets.only(
                      bottom: i == group.items.length - 1 ? 0 : AppSpacing.md,
                    ),
                    child: itemBuilder(context, group.items[i], options.mode),
                  )
                : RuledItem(
                    position: RuledPosition.of(i, group.items.length),
                    child: itemBuilder(context, group.items[i], options.mode),
                  ),
          const SizedBox(height: AppSpacing.md),
        ],
        ?footer,
      ],
    );
  }
}
