import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';

class const LeaseAsyncGroup<T>({
  super.key,
  required final String title,
  required final LoadState<List<T>> state,
  required final VoidCallback onRetry,
  required final String emptyMessage,
  required final Widget Function(BuildContext context, T item) rowBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = state.dataOrNull;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: title),
        if (state case Failed<List<T>>(:final message))
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InlineMessage(message: message),
              TextButton(onPressed: onRetry, child: const Text('Réessayer')),
            ],
          ),
        if (items == null && state is! Failed<List<T>>)
          Skeleton(kind: SkeletonKind.compact, label: 'Chargement : $title')
        else if (items != null && items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              emptyMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          )
        else if (items != null)
          RuledGroup(
            children: [for (final item in items) rowBuilder(context, item)],
          ),
      ],
    );
  }
}
