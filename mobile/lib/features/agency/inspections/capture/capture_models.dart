import 'dart:typed_data';

import '../models/inspection.dart';
import '../models/inspection_element.dart';
import 'pdf_image.dart';

/// Élément à inscrire au PDF, photos comprises (octets déjà obtenus).
class const CaptureElement({
  required final String zone,
  required final String type,
  required final ElementCondition condition,
  final String comment = '',
  final String meter = '',
  final List<Uint8List> photos = const [],
}) {}

class const SignatureImage({
  required final Uint8List png,
  required final PdfImage pdf,
}) {}

/// Un signataire : il signe au doigt ou refuse en donnant un motif.
class const CaptureSignature({
  required final String name,
  required final String capacity,
  final SignatureImage? image,
  final String? refusalReason,
  final DateTime? decidedOn,
}) {
  bool get signed => image != null;

  bool get refused => refusalReason != null;

  Signatory? toSignatory() {
    final date = decidedOn;
    if (date == null || !(signed || refused)) return null;
    return Signatory(
      name: name,
      capacity: capacity,
      date: date,
      outcome: refused ? SignatoryOutcome.refused : SignatoryOutcome.signed,
      refusalReason: refusalReason,
    );
  }
}

class const CaptureHeader({
  required final String reference,
  required final InspectionKind kind,
  required final DateTime performedOn,
  required final InspectionPerformer performer,
  required final String agency,
  required final String leaseLabel,
  final String? unitLabel,
  final String? address,
  final String tenants = '',
  final InspectionClient? client,
}) {}

class const CaptureReport({
  required final CaptureHeader header,
  required final List<CaptureElement> elements,
  required final List<CaptureSignature> signatures,
  final String note = '',
  final bool preview = false,
}) {}
