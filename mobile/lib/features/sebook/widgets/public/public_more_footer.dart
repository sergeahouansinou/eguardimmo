import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'public_controls.dart';

/// Pied de liste paginée : « Afficher plus », attente de la page suivante ou
/// son échec avec reprise.
class const PublicMoreFooter({
  super.key,
  required final bool hasMore,
  required final bool loading,
  required final String? failure,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final message = failure;
    if (message != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          spacing: 2,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                color: HomeColors.error,
              ),
            ),
            PublicTextAction(label: 'Réessayer', onTap: onMore),
          ],
        ),
      );
    }
    if (!hasMore) return const SizedBox.shrink();
    return Center(
      child: PublicTextAction(
        label: 'Afficher plus',
        fontSize: 13,
        onTap: onMore,
      ),
    );
  }
}
