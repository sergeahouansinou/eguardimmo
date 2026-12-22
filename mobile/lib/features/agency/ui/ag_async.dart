import 'package:flutter/material.dart';

import '../../../core/state/load_state.dart';
import '../../../core/widgets/skeleton.dart';
import 'ag_buttons.dart';
import 'ag_style.dart';

/// Chargement d'un bloc d'une page agence : silhouette de liste animée.
class const AgLoading({
  super.key,
  final double height = 200,
  final int rows = 3,
  final String label = 'Chargement en cours',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Skeleton(kind: SkeletonKind.list, rows: rows, label: label),
  );
}

/// Échec d'un bloc : le message du serveur et toujours une reprise.
class const AgFailure({
  super.key,
  required final String message,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      child: Column(
        spacing: 4,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: AgC.text2,
              ),
            ),
          ),
          AgTextButton(label: 'Réessayer', onPressed: onRetry),
        ],
      ),
    );
  }
}

/// Les états d'un chargement dans une page agence : silhouette animée,
/// données (avec le message d'échec d'une relecture au-dessus) ou échec
/// avec reprise. Aucun chemin silencieux.
class const AgAsync<T>({
  super.key,
  required final LoadState<T> state,
  required final VoidCallback onRetry,
  required final Widget Function(BuildContext context, T data) builder,
  final double loadingHeight = 200,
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
            AgFailure(message: message, onRetry: onRetry),
            content,
          ],
        ),
        _ => content,
      };
    }
    return switch (state) {
      Failed<T>(:final message) => AgFailure(
        message: message,
        onRetry: onRetry,
      ),
      _ => AgLoading(height: loadingHeight),
    };
  }
}
