import 'package:flutter/material.dart';

enum SubjectType(
  final String key,
  final String label,
  final String plural,
  final IconData icon,
) {
  organization('organization', 'Agence', 'Agence', Icons.business_outlined),
  unit('unit', 'Lot', 'Biens et lots', Icons.home_work_outlined),
  party(
    'party',
    'Locataire ou tiers',
    'Locataires et tiers',
    Icons.person_outline_rounded,
  ),
  equipment('equipment', 'Équipement', 'Équipements', Icons.build_outlined),
  lease('lease', 'Bail', 'Baux', Icons.assignment_outlined),
  mandate('mandate', 'Mandat', 'Mandats', Icons.handshake_outlined);

  static SubjectType? named(String key) {
    for (final type in values) {
      if (type.key == key) return type;
    }
    return null;
  }
}

enum LibraryKind(
  final String key,
  final String label,
  final IconData icon,
  final SubjectType? requiredSubject,
) {
  mandate('mandate', 'Mandat', Icons.handshake_outlined, SubjectType.mandate),
  lease('lease', 'Bail', Icons.assignment_outlined, SubjectType.lease),
  diagnostic('diagnostic', 'Diagnostic', Icons.fact_check_outlined, null),
  photo('photo', 'Photo', Icons.photo_camera_outlined, null),
  quote('quote', 'Devis', Icons.request_quote_outlined, null),
  compliance('compliance', 'Conformité', Icons.verified_outlined, null),
  report('report', 'Rapport', Icons.summarize_outlined, null),
  other('other', 'Autre', Icons.folder_outlined, null);

  static LibraryKind parse(String value) {
    for (final kind in values) {
      if (kind.key == value) return kind;
    }
    throw FormatException('Nature de document inconnue : $value');
  }
}

enum ScanStatus(final String key, final String label, final String detail) {
  pending(
    'pending',
    'Analyse en cours',
    'Le fichier est en cours d’analyse antivirus : il sera consultable dès que l’analyse sera terminée.',
  ),
  clean('clean', 'Analysé, sain', 'Aucune menace détectée.'),
  infected(
    'infected',
    'Infecté',
    'Un logiciel malveillant a été détecté : le fichier est bloqué et ne peut être ni ouvert ni partagé.',
  ),
  unverifiable(
    'unverifiable',
    'Analyse impossible',
    'L’analyseur n’a pas pu répondre : le fichier reste bloqué et l’analyse sera retentée. Il n’est pas considéré comme infecté.',
  );

  bool get readable => this == clean;

  static ScanStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('État d’analyse inconnu : $value');
  }
}
