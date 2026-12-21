import 'package:flutter/material.dart';

import '../../../../../core/state/load_state.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/inline_message.dart';

/// Résultats d'une recherche dans une feuille : chargement, échec avec
/// reprise, vide, ou les lignes fournies par [rowBuilder].
class const LookupResults<T>({
  super.key,
  required final LoadState<List<T>> state,
  required final VoidCallback onRetry,
  required final Widget Function(T item) rowBuilder,
  final String emptyMessage = 'Aucun résultat.',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = state.dataOrNull;
    return switch (state) {
      Failed<List<T>>(:final message) when items == null => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InlineMessage(message: message),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
      _ when items == null || state.isLoading && items.isEmpty => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      ),
      _ when items.isEmpty => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Text(
          emptyMessage,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: context.palette.textMuted),
        ),
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final item in items) rowBuilder(item)],
      ),
    };
  }
}
