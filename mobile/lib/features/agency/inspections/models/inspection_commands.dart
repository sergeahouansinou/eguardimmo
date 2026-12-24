import 'dart:typed_data';

import 'inspection.dart';
import 'inspection_element.dart';
import 'inspection_remark.dart';

/// Brouillon d'état des lieux : le bail, le type et la réalisation. Les
/// signataires et le PDF viennent à la clôture.
class const InspectionDraft({
  required final String leaseId,
  required final InspectionKind kind,
  required final DateTime performedOn,
  required final InspectionPerformer performer,
  final bool? exitMatchesEntry,
  final String notes = '',
}) {}

class const ElementPhotoUpload({
  required final Uint8List bytes,
  required final String name,
}) {}

class const ElementDraft({
  required final String zone,
  required final String type,
  required final ElementCondition condition,
  final String comment = '',
  final String meterReading = '',
  final List<ElementPhotoUpload> photos = const [],
}) {
  static const maxPhotos = 5;

  String get fingerprint =>
      '$zone|$type|${condition.key}|$comment|$meterReading|${photos.map((p) => '${p.name}:${p.bytes.length}').join(',')}';
}

class const InspectionPdf({
  required final Uint8List bytes,
  required final String name,
}) {}

class const CloseCommand({
  required final int lockVersion,
  required final InspectionPdf pdf,
  required final List<Signatory> signatories,
  required final InspectionClient client,
  final ElementPhotoUpload? identityPhoto,
}) {}

class const RemarkAnswerCommand({
  required final RemarkAnswer answer,
  required final String body,
}) {}
