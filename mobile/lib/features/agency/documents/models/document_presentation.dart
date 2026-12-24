import 'package:flutter/widgets.dart';

import '../../../../core/utils/formatters.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_file_icons.dart';
import 'document_kinds.dart';
import 'documents_overview.dart';
import 'library_document.dart';

/// Icône et teinte de la pastille d'une nature de document (maquette : les
/// mandats en teal, les baux en bleu, les diagnostics en alerte, le reste en
/// gris).
({IconData icon, AgTone tone}) kindStyle(LibraryKind kind) => switch (kind) {
  LibraryKind.mandate => (icon: AgFileIcons.mandate, tone: AgTone.info),
  LibraryKind.lease => (icon: AgFileIcons.mandate, tone: AgTone.info),
  LibraryKind.diagnostic => (icon: AgFileIcons.diagnostic, tone: AgTone.warn),
  LibraryKind.compliance => (icon: AgFileIcons.diagnostic, tone: AgTone.warn),
  LibraryKind.photo => (icon: AgFileIcons.photo, tone: AgTone.neutral),
  LibraryKind.quote ||
  LibraryKind.report ||
  LibraryKind.other => (icon: AgFileIcons.other, tone: AgTone.neutral),
};

/// Statut affiché sous un document : l'archivage prime, puis l'analyse
/// antivirus tant qu'elle n'a pas conclu à un fichier sain.
({String label, AgTone tone})? documentBadge(LibraryDocument document) {
  if (document.archived) return (label: 'Archivé', tone: AgTone.neutral);
  return switch (document.file.scanStatus) {
    ScanStatus.clean => null,
    ScanStatus.pending => (label: 'Analyse en cours', tone: AgTone.warn),
    ScanStatus.unverifiable => (label: 'Non vérifié', tone: AgTone.neutral),
    ScanStatus.infected => (label: 'Infecté', tone: AgTone.error),
  };
}

String documentSubject(DocumentSubject? subject, DocumentsOverview? overview) {
  if (subject == null) return 'Sans rattachement';
  return overview?.labelOf(subject) ?? subject.typeLabel;
}

String documentMeta(LibraryDocument document) =>
    '${Formatters.fileSize(document.file.sizeBytes)} · '
    '${Formatters.dateLong(document.createdAt.toLocal())}';

/// Rattachements proposés par le filtre : le serveur ne les sépare pas de la
/// liste, le filtrage porte sur les pages déjà lues.
enum SubjectFilter(final String label, final String? typeKey) {
  all('Tous', null),
  unit('Lots', 'unit'),
  lease('Baux', 'lease'),
  mandate('Mandats', 'mandate');

  bool accepts(DocumentSubject? subject) =>
      typeKey == null || subject?.typeKey == typeKey;
}

/// Catégories de la maquette, dans l'ordre de la sélection et de la feuille
/// d'ajout.
const libraryCategories = [
  LibraryKind.mandate,
  LibraryKind.lease,
  LibraryKind.diagnostic,
  LibraryKind.photo,
  LibraryKind.other,
];

String categoryLabel(LibraryKind kind) => switch (kind) {
  LibraryKind.mandate => 'Mandats',
  LibraryKind.lease => 'Baux',
  LibraryKind.diagnostic => 'Diagnostics',
  LibraryKind.photo => 'Photos',
  _ => 'Autres',
};

/// Une catégorie « Autres » regroupe tout ce que les quatre premières
/// n'accueillent pas (devis, rapports, conformité…).
LibraryKind categoryOf(LibraryKind kind) =>
    libraryCategories.contains(kind) ? kind : LibraryKind.other;
