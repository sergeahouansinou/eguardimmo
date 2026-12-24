import 'package:flutter/material.dart';

import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_dock.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';

/// Page de formulaire des paramètres : champs, erreurs sous les champs, pied
/// « Sauvegarder ». Un rôle sans droit d'écriture voit la page en lecture et
/// un bouton inactif ; le serveur reste juge.
class const SettingsFormPage({
  super.key,
  required final String title,
  required final bool canEdit,
  required final bool busy,
  required final VoidCallback onSave,
  required final List<Widget> children,
  final String? failure,
  final String? summary,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AgPage(
      title: title,
      dock: AgDock(
        primary: AgButton(
          label: 'Sauvegarder',
          busy: busy,
          onPressed: canEdit ? onSave : null,
        ),
      ),
      children: [
        if (!canEdit)
          const AgNote(
            text: 'Seuls les titulaires et les administrateurs peuvent modifier ces paramètres.',
          ),
        for (final child in children)
          AbsorbPointer(absorbing: !canEdit, child: child),
        if (summary case final summary?) _Alert(summary),
        if (failure case final failure?) _Alert(failure),
      ],
    );
  }
}

class const _Alert(final String message) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Semantics(liveRegion: true, child: Text(message, style: AgText.error));
}
