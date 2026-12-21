import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/inline_message.dart';

/// Pied de liste paginée : « Afficher plus », l'échec de la page suivante
/// reste visible avec sa reprise.
class const LoadMoreFooter({
  super.key,
  required final bool hasMore,
  required final bool loading,
  required final String? failure,
  required final VoidCallback onLoadMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!hasMore) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.sm,
        AppSpacing.screenGutter,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failure case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppButton(
            label: failure == null ? 'Afficher plus' : 'Réessayer',
            style: AppButtonStyle.outline,
            expanded: true,
            loading: loading,
            onPressed: loading ? null : onLoadMore,
          ),
        ],
      ),
    );
  }
}
