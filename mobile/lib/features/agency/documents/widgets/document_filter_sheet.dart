import 'package:flutter/material.dart';

import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_pill_button.dart';
import '../models/document_presentation.dart';

typedef DocumentFilters = ({SubjectFilter subject, bool withArchived});

/// Feuille « Filtrer les documents » : rattachement et archives. Renvoie le
/// filtre choisi, ou `null` quand la feuille est refermée sans appliquer ;
/// « Réinitialiser » renvoie le filtre par défaut.
Future<DocumentFilters?> showDocumentFilters(
  BuildContext context, {
  required DocumentFilters current,
}) => showAgSheet<DocumentFilters>(
  context,
  builder: (sheet) => _FilterSheet(current: current),
);

class const _FilterSheet({required final DocumentFilters current})
    extends StatefulWidget {
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState() extends State<_FilterSheet> {
  late SubjectFilter _subject = widget.current.subject;
  late bool _withArchived = widget.current.withArchived;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AgSheetTitle(title: 'Filtrer les documents'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                AgFieldSet(
                  children: [
                    AgFieldRow(
                      label: 'Rattaché à',
                      stacked: true,
                      child: AgSegments<SubjectFilter>(
                        semanticLabel: 'Rattaché à',
                        options: [
                          for (final item in SubjectFilter.values)
                            (item, item.label),
                        ],
                        selected: _subject,
                        onSelected: (value) => setState(() => _subject = value),
                      ),
                    ),
                    AgSwitchRow(
                      label: 'Afficher les documents archivés',
                      value: _withArchived,
                      onChanged: (value) =>
                          setState(() => _withArchived = value),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: AgPillButton(
                        label: 'Réinitialiser',
                        onPressed: () => Navigator.of(context).pop((
                          subject: SubjectFilter.all,
                          withArchived: false,
                        )),
                      ),
                    ),
                    Expanded(
                      child: AgButton(
                        label: 'Appliquer',
                        onPressed: () => Navigator.of(
                          context,
                        ).pop((subject: _subject, withArchived: _withArchived)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
