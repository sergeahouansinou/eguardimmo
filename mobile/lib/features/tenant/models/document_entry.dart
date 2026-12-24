import '../../../core/utils/formatters.dart';
import 'insurance_submission.dart';
import 'lease_document.dart';
import 'rent_receipt.dart';
import 'tenant_inspection.dart';

enum DocumentCategory(final String label) {
  lease('Bail'),
  receipt('Quittances'),
  inspection('États des lieux'),
  insurance('Assurance'),
}

/// Une pièce de l'onglet Documents, quelle que soit son origine.
class const DocumentEntry({
  required final DocumentCategory category,
  required final String key,
  required final String name,
  required final String detail,
  required final DateTime date,
  required final String dateLabel,
  required final String format,
  required final String size,
  final LeaseDocument? leaseDocument,
  final String? leaseId,
  final RentReceipt? receipt,
  final TenantInspection? inspection,
  final InsuranceSubmission? insurance,
  final bool available = true,
}) {
  factory DocumentEntry.lease(String leaseId, LeaseDocument d) {
    final shared = d.sharedAt?.toLocal();
    final size = d.sizeBytes;
    return DocumentEntry(
      category: DocumentCategory.lease,
      key: 'lease:${d.id}',
      name: d.fileName ?? d.kindLabel,
      detail: [
        d.kindLabel,
        if (shared != null) Formatters.dateLong(shared),
        if (size != null) Formatters.fileSize(size),
      ].join(' · '),
      date: shared ?? DateTime.fromMillisecondsSinceEpoch(0),
      dateLabel: 'Partagé le',
      format: d.isPdf ? 'PDF' : 'Image',
      size: size == null ? 'Non communiquée' : Formatters.fileSize(size),
      leaseDocument: d,
      leaseId: leaseId,
      available: d.openable,
    );
  }

  factory DocumentEntry.fromReceipt(RentReceipt r) => DocumentEntry(
    category: DocumentCategory.receipt,
    key: 'receipt:${r.id}',
    name: 'Quittance ${r.number}',
    detail: [
      'Quittance de loyer',
      Formatters.dateLong(r.issuedOn),
      if (r.isVoid) 'annulée',
    ].join(' · '),
    date: r.issuedOn,
    dateLabel: 'Émise le',
    format: 'PDF',
    size: 'Généré à la demande',
    receipt: r,
  );

  factory DocumentEntry.fromInspection(TenantInspection i) => DocumentEntry(
    category: DocumentCategory.inspection,
    key: 'inspection:${i.id}',
    name: i.label,
    detail: '${i.performerLabel} · figé après publication',
    date: i.performedOn,
    dateLabel: 'Réalisé le',
    format: 'PDF',
    size: 'Généré à la demande',
    inspection: i,
  );

  factory DocumentEntry.fromInsurance(InsuranceSubmission s) => DocumentEntry(
    category: DocumentCategory.insurance,
    key: 'insurance:${s.id}',
    name: 'Attestation ${s.insurer}',
    detail: '${s.statusLabel} · du ${Formatters.dateLong(s.startsOn)}',
    date: s.startsOn,
    dateLabel: 'Début de couverture',
    format: 'PDF ou image',
    size: 'Généré à la demande',
    insurance: s,
    available: s.downloadable,
  );
}
