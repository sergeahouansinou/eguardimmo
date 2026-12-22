import 'package:flutter/material.dart';

import 'planche_style.dart';
import 'planche_text_button.dart';

/// État d'erreur : message centré sans cadre et « Réessayer » en bouton
/// texte (absent si `onRetry` est nul). Annoncé aux lecteurs d'écran.
class const PlancheErrorState({
  super.key,
  required final String message,
  final VoidCallback? onRetry,
  final String retryLabel = 'Réessayer',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final retry = onRetry;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Text(message, textAlign: TextAlign.center, style: PlancheText.body),
            if (retry != null)
              PlancheTextButton(label: retryLabel, onPressed: retry),
          ],
        ),
      ),
    );
  }
}
