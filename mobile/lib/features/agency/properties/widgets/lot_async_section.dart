import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../ui/ag_style.dart';
import 'lot_blocks.dart';

/// Contenu d'un onglet défilant : les données s'affichent en place ; sans
/// donnée, un cadre de hauteur fixe porte le chargement ou l'erreur.
class const LotAsyncSection<T>({
  super.key,
  required final LoadState<T> state,
  required final VoidCallback onRetry,
  required final Widget Function(BuildContext context, T data) builder,
  final SkeletonKind skeleton = SkeletonKind.list,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final data = state.dataOrNull;
    if (data == null) {
      return SizedBox(
        height: 280,
        child: AsyncBody<T>(
          state: state,
          onRetry: onRetry,
          skeleton: skeleton,
          builder: builder,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (state case Failed<T>(:final message)) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: AgText.of(12, 16, color: AgColors.error),
            ),
          ),
          LotTextLink(label: 'Réessayer', onTap: onRetry),
        ],
        builder(context, data),
      ],
    );
  }
}
