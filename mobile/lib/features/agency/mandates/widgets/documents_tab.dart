import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate_file_rows.dart';
import 'mandate_icons.dart';

/// Pièces du mandat : une ligne par fichier, interrupteur « Partagé ».
List<Widget> documentsChildren({
  required LoadState<List<MandateFileRow>> state,
  required bool canShare,
  required bool busy,
  required ValueChanged<MandateFileRow> onToggle,
  required ValueChanged<MandateFileRow> onOpen,
  required VoidCallback onRetry,
}) {
  final rows = state.dataOrNull;
  if (rows == null) {
    return [
      if (state is Failed<List<MandateFileRow>>)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(state.message, style: KitText.error),
            KitTextButton(label: 'Réessayer', onPressed: onRetry),
          ],
        )
      else
        const Text('Chargement des documents…', style: KitText.sub),
    ];
  }
  if (rows.isEmpty) {
    return const [
      KitEmpty(
        icon: MandateIcons.document,
        title: 'Aucun document',
        message: 'Ajoutez les pièces du mandat pour les partager avec le propriétaire.',
      ),
    ];
  }
  return [
    KitRegister(
      children: [
        for (final row in rows)
          _DocumentRow(
            row: row,
            enabled: canShare && row.readable && !busy,
            onToggle: () => onToggle(row),
            onOpen: () => onOpen(row),
          ),
      ],
    ),
  ];
}

class const _DocumentRow({
  required final MandateFileRow row,
  required final bool enabled,
  required final VoidCallback onToggle,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final date = row.date;
    final subtitle = !row.readable
        ? '${row.kindLabel} · analyse en cours'
        : date == null
        ? row.kindLabel
        : '${row.kindLabel} · ${MandateText.day(date)}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Ouvrir ${row.name}',
              excludeSemantics: true,
              child: InkWell(
                onTap: row.readable ? onOpen : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    spacing: 10,
                    children: [
                      const Icon(
                        MandateIcons.document,
                        size: 20,
                        color: KitColors.accentDark,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KitText.title.copyWith(fontSize: 13),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KitText.tiny,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .2,
            ),
            child: const Text(
              'Partagé',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KitText.tiny,
            ),
          ),
          KitSwitch(
            value: row.shared,
            label: 'Partager ${row.name} avec le propriétaire',
            onChanged: enabled ? (_) => onToggle() : null,
          ),
        ],
      ),
    );
  }
}
