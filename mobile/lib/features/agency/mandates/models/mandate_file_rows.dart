import 'mandate_documents.dart';
import 'mandate_enums.dart';

/// Ligne de l'onglet Documents : une pièce du mandat, partagée ou non avec le
/// mandant. Les pièces viennent de la vue d'ensemble (partagées, retirées du
/// partage, mandat signé) et de la bibliothèque (déposées, jamais partagées).
class const MandateFileRow({
  required final String fileId,
  required final String name,
  required final String kindLabel,
  required final DateTime? date,
  required final bool shared,
  required final bool readable,
  required final MandateDocumentKind shareKind,
  required final String? shareId,
}) {
  static const _overviewKinds = {
    'mandate': ('Mandat', MandateDocumentKind.mandate),
    'signed_mandate': ('Mandat', MandateDocumentKind.mandate),
    'amendment': ('Avenant', MandateDocumentKind.other),
    'diagnostic': ('Diagnostic', MandateDocumentKind.diagnostic),
    'insurance': ('Assurance', MandateDocumentKind.insurance),
    'other': ('Autre', MandateDocumentKind.other),
  };

  static const _libraryKinds = {
    'mandate': ('Mandat', MandateDocumentKind.mandate),
    'lease': ('Bail', MandateDocumentKind.other),
    'diagnostic': ('Diagnostic', MandateDocumentKind.diagnostic),
    'photo': ('Photo', MandateDocumentKind.other),
    'quote': ('Devis', MandateDocumentKind.other),
    'compliance': ('Conformité', MandateDocumentKind.other),
    'report': ('Rapport', MandateDocumentKind.other),
    'other': ('Autre', MandateDocumentKind.other),
  };

  static List<MandateFileRow> build({
    required List<OverviewDocument> overview,
    required List<LibraryFile> library,
    required List<MandateDocument> shares,
  }) {
    String? activeShare(String fileId) {
      for (final share in shares) {
        if (share.storedFileId == fileId && share.isShared) return share.id;
      }
      return null;
    }

    final rows = <MandateFileRow>[
      for (final document in overview)
        MandateFileRow(
          fileId: document.fileId,
          name: document.name,
          kindLabel: (_overviewKinds[document.kind] ?? ('Autre', null)).$1,
          date: document.date,
          shared: document.isShared,
          readable: true,
          shareKind:
              (_overviewKinds[document.kind]?.$2) ?? MandateDocumentKind.other,
          shareId: activeShare(document.fileId),
        ),
    ];
    final known = {for (final row in rows) row.fileId};
    for (final file in library) {
      if (known.contains(file.fileId)) continue;
      final kind =
          _libraryKinds[file.kind] ?? ('Autre', MandateDocumentKind.other);
      rows.add(
        MandateFileRow(
          fileId: file.fileId,
          name: file.name,
          kindLabel: kind.$1,
          date: file.filedAt?.toLocal(),
          shared: activeShare(file.fileId) != null,
          readable: file.readable,
          shareKind: kind.$2,
          shareId: activeShare(file.fileId),
        ),
      );
    }
    return rows;
  }
}
