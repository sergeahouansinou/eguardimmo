import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../models/documents_overview.dart';
import '../models/library_document.dart';
import 'document_row.dart';

class const DocumentFacts({
  super.key,
  required final LibraryDocument document,
  final DocumentsOverview? overview,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final file = document.file;
    final retention = file.retentionUntil;
    final archivedAt = document.archivedAt;
    return RuledFacts(
      children: [
        KeyValueRow(label: 'Nature', value: document.kind.label),
        KeyValueRow(
          label: 'Rattachement',
          value: subjectText(document.subject, overview),
        ),
        KeyValueRow(label: 'Type de fichier', value: file.typeLabel),
        KeyValueRow(
          label: 'Taille',
          value: Formatters.fileSize(file.sizeBytes),
        ),
        KeyValueRow(
          label: 'Analyse antivirus',
          value: file.scanStatus.label,
          tone: scanTone(file.scanStatus),
        ),
        KeyValueRow(
          label: 'Déposé le',
          value: Formatters.dateTime(document.createdAt.toLocal()),
        ),
        KeyValueRow(
          label: 'Conservation',
          value: retention == null
              ? 'Aucune durée fixée'
              : 'Jusqu’au ${Formatters.dateLong(retention.toLocal())}',
        ),
        KeyValueRow(
          label: 'État',
          value: archivedAt == null
              ? 'Actif'
              : 'Archivé le ${Formatters.dateLong(archivedAt.toLocal())}',
        ),
      ],
    );
  }
}
