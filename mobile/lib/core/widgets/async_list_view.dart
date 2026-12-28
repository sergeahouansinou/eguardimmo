import 'package:flutter/material.dart';

import '../state/load_state.dart';
import '../theme/app_spacing.dart';
import 'async_body.dart';
import 'ruled.dart';
import 'skeleton.dart';

/// Liste rafraîchissable d'une collection chargée : mêmes quatre états que
/// [AsyncBody], éventuellement un en-tête, un pied de liste explicatif.
class const AsyncListView<T>({
  super.key,
  required final LoadState<List<T>> state,
  required final Future<void> Function() onRefresh,
  required final String emptyMessage,
  required final Widget Function(BuildContext context, T item) itemBuilder,
  final List<Widget> header = const [],
  final String? footer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: AsyncBody<List<T>>(
        state: state,
        onRetry: onRefresh,
        isEmpty: (items) => items.isEmpty,
        emptyMessage: emptyMessage,
        skeleton: SkeletonKind.list,
        builder: (context, items) => ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.md,
            AppSpacing.screenGutter,
            AppSpacing.screenGutter + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: header.length + items.length + (footer == null ? 0 : 1),
          itemBuilder: (context, index) {
            if (index < header.length) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: header[index],
              );
            }
            final itemIndex = index - header.length;
            if (itemIndex == items.length) {
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Text(
                  footer!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              );
            }
            return RuledItem(
              position: RuledPosition.of(itemIndex, items.length),
              child: itemBuilder(context, items[itemIndex]),
            );
          },
        ),
      ),
    );
  }
}
