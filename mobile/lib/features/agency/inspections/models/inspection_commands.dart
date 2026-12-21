import 'dart:typed_data';

import 'inspection.dart';
import 'inspection_remark.dart';

/// Métadonnées d'un état des lieux, communes à l'enregistrement et à la
/// correction d'un brouillon. `exitMatchesEntry` ne vaut que pour une sortie.
class const InspectionMeta({
  required final InspectionKind kind,
  required final DateTime performedOn,
  required final InspectionPerformer performer,
  required final List<Signatory> signatories,
  final bool? exitMatchesEntry,
}) {}

class const InspectionPdf({
  required final Uint8List bytes,
  required final String name,
}) {
  String get fingerprint => '$name|${bytes.length}|${Object.hashAll(bytes)}';
}

class const RemarkAnswerCommand({
  required final RemarkAnswer answer,
  required final String body,
}) {}
