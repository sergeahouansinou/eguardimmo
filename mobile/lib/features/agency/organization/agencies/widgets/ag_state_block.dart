import 'package:flutter/material.dart';

import '../../../../../core/state/load_state.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/skeleton.dart';

/// Chargement, échec et reprise d'un écran sans donnée : à poser dans la
/// liste d'une `AgPage`, dont la hauteur n'est pas bornée.
class const AgStateBlock<T>({
  super.key,
  required final LoadState<T> state,
  required final VoidCallback onRetry,
  final double height = 420,
  final SkeletonKind skeleton = SkeletonKind.list,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: AsyncBody<T>(
      state: state,
      onRetry: onRetry,
      skeleton: skeleton,
      builder: (_, _) => const SizedBox.shrink(),
    ),
  );
}
