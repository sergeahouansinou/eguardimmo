import 'package:flutter/material.dart';

import '../../state/load_state.dart';
import '../skeleton.dart';
import 'planche_error_state.dart';
import 'planche_icons.dart';
import 'planche_note.dart';
import 'planche_style.dart';

/// Les quatre états d'un chargement à la manière des planches : squelette,
/// contenu, état vide, erreur avec reprise. Un échec d'actualisation garde
/// le contenu déjà chargé et affiche son message au-dessus.
class const PlancheLoadBody<T>({
  super.key,
  required final LoadState<T> state,
  required final VoidCallback onRetry,
  required final Widget Function(BuildContext context, T data) builder,
  required final Widget Function(BuildContext context) emptyBuilder,
  final bool Function(T data)? isEmpty,
  final SkeletonKind skeleton = SkeletonKind.list,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final data = state.dataOrNull;
    if (data != null) {
      if (isEmpty?.call(data) ?? false) return emptyBuilder(context);
      final content = builder(context, data);
      if (state case Failed<T>(:final message)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PlancheLayout.edge,
                8,
                PlancheLayout.edge,
                0,
              ),
              child: PlancheNote(
                text: message,
                icon: PlancheIcons.exclamationmarkCircle,
                tone: PlancheTone.danger,
              ),
            ),
            Expanded(child: content),
          ],
        );
      }
      return content;
    }
    return switch (state) {
      Failed<T>(:final message) => Center(
        child: SingleChildScrollView(
          child: PlancheErrorState(message: message, onRetry: onRetry),
        ),
      ),
      _ => Skeleton(kind: skeleton),
    };
  }
}
