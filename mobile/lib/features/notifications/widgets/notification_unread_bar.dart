import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

/// Barre `.unb` : point teal, compteur de non lues et sélecteur
/// Toutes / Non lues.
class const NotificationUnreadBar({
  super.key,
  required final int unread,
  required final bool unreadOnly,
  required final ValueChanged<bool> onFilter,
}) extends StatelessWidget {
  static String label(int unread) => switch (unread) {
    0 => 'Tout est lu',
    1 => '1 non lue',
    _ => '$unread non lues',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
      child: Row(
        spacing: 8,
        children: [
          const ExcludeSemantics(
            child: SizedBox.square(
              dimension: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: PlancheColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              label(unread),
              style: const TextStyle(
                fontSize: 13,
                height: 20 / 13,
                fontWeight: FontWeight.w600,
                color: PlancheColors.accentDark,
              ),
            ),
          ),
          PlancheStatusFilter<bool>(
            options: const [
              PlancheStatusOption(value: false, label: 'Toutes'),
              PlancheStatusOption(value: true, label: 'Non lues'),
            ],
            selected: unreadOnly,
            onSelected: onFilter,
          ),
        ],
      ),
    );
  }
}
