import 'package:flutter/material.dart';

import '../../sebook/widgets/home/home_sheet.dart';
import '../../spaces/widgets/space_style.dart';
import 'owner_icons.dart';

enum PropertyAction(final IconData icon, final String label) {
  open(OwnerIcons.open, 'Voir la fiche'),
  statements(OwnerIcons.report, 'Relevés de gestion'),
  write(OwnerIcons.write, 'Écrire à l’agence'),
  close(OwnerIcons.close, 'Fermer'),
}

/// Feuille d'actions d'un bien ; renvoie l'action choisie, `null` si fermée.
Future<PropertyAction?> showPropertySheet(
  BuildContext context, {
  required String title,
}) => showHomeSheet<PropertyAction>(
  context,
  builder: (sheet) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.centerLeft,
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  height: 24 / 17,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.text,
                ),
              ),
            ),
          ),
          for (final action in PropertyAction.values)
            InkWell(
              onTap: () =>
                  Navigator.of(sheet)
                      .pop(action == PropertyAction.close ? null : action),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    spacing: 12,
                    children: [
                      Icon(
                        action.icon,
                        size: 20,
                        color: action == PropertyAction.close
                            ? HomeColors.text2
                            : HomeColors.muted,
                      ),
                      Expanded(
                        child: Text(
                          action.label,
                          style: TextStyle(
                            fontSize: 15,
                            height: 20 / 15,
                            color: action == PropertyAction.close
                                ? HomeColors.text2
                                : HomeColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  ),
);
