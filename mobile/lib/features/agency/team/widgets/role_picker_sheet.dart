import 'package:flutter/material.dart';

import '../../org_ui/ag_overlays.dart';
import '../models/team_enums.dart';
import 'role_presentation.dart';

/// Feuille « Sélectionner un rôle » : les rôles invitables, le courant coché.
/// Renvoie le rôle choisi, ou null si la feuille est fermée.
Future<MemberRole?> showRolePicker(
  BuildContext context, {
  MemberRole? current,
}) => showAgSheet<MemberRole>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AgSheetTitle(title: 'Sélectionner un rôle'),
      Flexible(
        child: SingleChildScrollView(
          child: Column(
            children: [
              for (final role in MemberRole.invitable)
                AgSheetOption(
                  label: role.label,
                  description: role.description,
                  checkable: true,
                  selected: role == current,
                  onTap: () => Navigator.of(sheet).pop(role),
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    ],
  ),
);
