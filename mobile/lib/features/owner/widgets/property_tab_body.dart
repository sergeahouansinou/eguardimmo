import 'package:flutter/material.dart';

import '../../../core/state/load_state.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';

/// Contenu d'un onglet chargé à la demande : squelette, échec avec reprise,
/// ou données.
class const PropertyTabBody<T>({
  super.key,
  required final LoadState<T> state,
  required final VoidCallback onRetry,
  required final Widget Function(T data) builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final data = state.dataOrNull;
    if (data != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (state case Failed<T>(:final message))
            _Failure(message: message, onRetry: onRetry),
          builder(data),
        ],
      );
    }
    return switch (state) {
      Failed<T>(:final message) => _Failure(message: message, onRetry: onRetry),
      _ => const Skeleton(kind: SkeletonKind.compact, bare: false),
    };
  }
}

class const _Failure({
  required final String message,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NoteLine(icon: SpIcons.warning, text: message),
        SpTextButton(label: 'Réessayer', onPressed: onRetry),
      ],
    );
  }
}
