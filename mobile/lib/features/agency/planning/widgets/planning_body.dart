import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/planche/planche.dart';

/// Les trois états d'un chargement dans un écran de planche : squelette,
/// échec avec reprise, contenu. Un échec d'actualisation garde le contenu et
/// annonce le message au-dessus.
class const PlanningBody<T>({
  super.key,
  required final LoadState<T> state,
  required final VoidCallback onRetry,
  required final Widget Function(BuildContext context, T data) builder,
  final SkeletonKind skeleton = SkeletonKind.list,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final data = state.dataOrNull;
    if (data != null) {
      final content = builder(context, data);
      return switch (state) {
        Failed<T>(:final message) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
              child: PlancheNote(
                text: message,
                icon: PlancheIcons.warning,
                color: PlancheColors.error,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: PlancheTextButton(
                  label: 'Réessayer',
                  onPressed: onRetry,
                ),
              ),
            ),
            Expanded(child: content),
          ],
        ),
        _ => content,
      };
    }
    return switch (state) {
      Failed<T>(:final message) => SingleChildScrollView(
        child: PlancheEmpty(
          title: 'Chargement impossible',
          message: message,
          icon: PlancheIcons.warning,
          tone: PlancheTone.danger,
          action: PlancheTextButton(label: 'Réessayer', onPressed: onRetry),
        ),
      ),
      _ => Skeleton(kind: skeleton),
    };
  }
}
