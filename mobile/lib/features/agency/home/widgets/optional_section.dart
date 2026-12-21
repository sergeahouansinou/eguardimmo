import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/async_section.dart';

/// Section d'accueil dont la source peut être refusée au rôle courant : la
/// réponse chargée « sans données » (403) la retire de l'accueil.
bool isWithheld<T>(LoadState<T?> state) =>
    state is Loaded<T?> && state.data == null;

class const OptionalSection<T extends Object>({
  super.key,
  required final String title,
  required final LoadState<T?> state,
  required final VoidCallback onRetry,
  required final Widget Function(BuildContext context, T data) builder,
  final String? emptyMessage,
  final bool Function(T data)? isEmpty,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AsyncSection<T>(
    title: title,
    state: state.map<T>((data) => data!),
    onRetry: onRetry,
    builder: builder,
    emptyMessage: emptyMessage,
    isEmpty: isEmpty,
  );
}
