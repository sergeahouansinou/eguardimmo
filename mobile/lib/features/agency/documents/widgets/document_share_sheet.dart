import 'package:flutter/material.dart';

import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_style.dart';

enum DocumentShareTarget(final String label, final IconData icon) {
  email('Envoyer par e-mail', AgIcons.send),
  link('Copier le lien sécurisé', AgFileIcons.link),
  owner('Partager avec le propriétaire', AgFileIcons.owner);

  /// Le serveur n'expose aucune route de partage : seul le téléchargement
  /// authentifié existe. Chaque choix le dit au lieu de simuler un succès.
  String get unavailable => switch (this) {
    email => 'Envoi par e-mail indisponible : le serveur ne propose pas ce partage. Utilisez Télécharger.',
    link => 'Lien sécurisé indisponible : le serveur ne propose pas de lien de partage. Utilisez Télécharger.',
    owner => 'Partage avec le propriétaire indisponible : le serveur ne propose pas ce partage. Utilisez Télécharger.',
  };
}

Future<DocumentShareTarget?> showDocumentShare(BuildContext context) =>
    showAgSheet<DocumentShareTarget>(
      context,
      builder: (sheet) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AgSheetTitle(title: 'Partager le document'),
            for (final target in DocumentShareTarget.values)
              AgSheetOption(
                label: target.label,
                icon: target.icon,
                onTap: () => Navigator.of(sheet).pop(target),
              ),
            AgSheetOption(
              label: 'Fermer',
              icon: AgIcons.close,
              onTap: () => Navigator.of(sheet).pop(),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
