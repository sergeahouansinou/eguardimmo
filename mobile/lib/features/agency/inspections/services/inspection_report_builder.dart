import 'dart:typed_data';

import '../capture/capture_models.dart';
import '../capture/inspection_report_pdf.dart';
import '../models/inspection.dart';
import '../models/inspection_row.dart';
import 'agency_inspections_service.dart';

/// Rédige le PDF d'un état des lieux à partir de la fiche du serveur : les
/// photos viennent de la copie mémoire, sinon du téléchargement.
class const InspectionReportBuilder(final AgencyInspectionsService _service) {
  Future<Uint8List> build({
    required String organization,
    required Inspection inspection,
    required InspectionRow? context,
    required String agency,
    required List<CaptureSignature> signatures,
    bool preview = false,
  }) async {
    final elements = <CaptureElement>[];
    for (final element in inspection.elements) {
      elements.add(
        CaptureElement(
          zone: element.zone,
          type: element.type,
          condition: element.condition,
          comment: element.comment ?? '',
          meter: element.meterLabel ?? '',
          photos: [
            for (final photo in element.photos)
              await _service.elementPhoto(organization, photo.id),
          ],
        ),
      );
    }
    return InspectionReportPdf.build(
      CaptureReport(
        header: CaptureHeader(
          reference: inspection.reference,
          kind: inspection.kind,
          performedOn: inspection.performedOn,
          performer: inspection.performer,
          agency: agency,
          leaseLabel: context?.leaseReference ?? inspection.reference,
          unitLabel: context?.title,
          address: context?.addressLine,
          tenants: context?.tenantNames.join(', ') ?? '',
          client: inspection.client,
        ),
        elements: elements,
        signatures: signatures,
        note: inspection.notes ?? '',
        preview: preview,
      ),
    );
  }
}
