import 'dart:typed_data';

import '../models/inspection.dart';
import 'pdf_image.dart';

enum ElementCondition(final String key, final String label, final bool defect) {
  good('good', 'Bon état', false),
  fresh('new', 'Neuf', false),
  damaged('damaged', 'Dégradé', true),
  missing('missing', 'Manquant', true),
  broken('broken', 'Cassé ou hors service', true),
}

class const CapturedPhoto({
  required final Uint8List bytes,
  required final String name,
}) {}

class const CaptureElement({
  required final String id,
  required final String area,
  required final String name,
  required final ElementCondition condition,
  final String comment = '',
  final String meter = '',
  final List<CapturedPhoto> photos = const [],
}) {
  static const maxPhotos = 5;
  static const maxPhotoBytes = 6 * 1024 * 1024;

  CaptureElement copyWith({
    String? area,
    String? name,
    ElementCondition? condition,
    String? comment,
    String? meter,
    List<CapturedPhoto>? photos,
  }) => CaptureElement(
    id: id,
    area: area ?? this.area,
    name: name ?? this.name,
    condition: condition ?? this.condition,
    comment: comment ?? this.comment,
    meter: meter ?? this.meter,
    photos: photos ?? this.photos,
  );
}

class const SignatureImage({
  required final Uint8List png,
  required final PdfImage pdf,
}) {}

/// Un signataire attendu : il signe au doigt ou refuse en donnant un motif.
class const CaptureSignature({
  required final String name,
  required final String capacity,
  final SignatureImage? image,
  final String? refusalReason,
  final DateTime? decidedOn,
}) {
  bool get signed => image != null;

  bool get refused => refusalReason != null;

  bool get decided => signed || refused;

  Signatory? toSignatory() => signed && decidedOn != null
      ? Signatory(name: name, capacity: capacity, date: decidedOn!)
      : null;
}

class const CaptureHeader({
  required final InspectionKind kind,
  required final DateTime performedOn,
  required final InspectionPerformer performer,
  required final String leaseLabel,
  final String? unitLabel,
  final String tenants = '',
}) {}

class const CaptureReport({
  required final CaptureHeader header,
  required final List<CaptureElement> elements,
  required final List<CaptureSignature> signatures,
  final String note = '',
}) {}

class const CaptureResult({
  required final Uint8List pdf,
  required final String fileName,
  required final List<Signatory> signatories,
}) {}
