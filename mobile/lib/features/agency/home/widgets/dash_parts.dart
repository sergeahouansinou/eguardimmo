import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../ui/ag_style.dart';

class const DashTitle(
  final String title, {
  super.key,
  final String? link,
  final VoidCallback? onLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: 6, bottom: link == null ? 8 : 0),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: AgText.section),
          ),
        ),
        if (link != null)
          Semantics(
            button: true,
            label: link,
            excludeSemantics: true,
            child: InkWell(
              onTap: onLink,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Center(
                  widthFactor: 1,
                  child: Text(link!, style: AgText.linkSmall),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class const DashCard({super.key, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AgColors.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: EgBrightness.pick(
          const Color(0xFFD9E1E3),
          EgTokens.darkBorderDefault,
        ),
      ),
    ),
    child: child,
  );
}

class const DashAsync<T>({
  super.key,
  required final LoadState<T> state,
  required final VoidCallback onRetry,
  required final Widget Function(T data) builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (state) {
    Loaded<T>(:final data) => builder(data),
    Failed<T>(:final message, :final previous) =>
      previous == null
          ? DashCard(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      message,
                      style: AgText.of(13, 18, color: AgColors.error),
                    ),
                    TextButton(
                      onPressed: onRetry,
                      child: Text('Réessayer', style: AgText.link),
                    ),
                  ],
                ),
              ),
            )
          : builder(previous),
    _ => const Skeleton(kind: SkeletonKind.compact),
  };
}
