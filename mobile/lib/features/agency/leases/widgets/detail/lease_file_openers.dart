import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/media/media_repository.dart';
import '../../../../../core/services/api_client.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_follow_up.dart';
import '../../services/lease_follow_up_service.dart';

Future<void> openSignedLease(
  BuildContext context, {
  required String organization,
  required Lease lease,
}) {
  final fileId = lease.signedFileId;
  if (fileId == null) return Future.value();
  final media = context.read<MediaRepository>();
  final service = context.read<LeaseFollowUpService>();
  return showDocumentViewer(
    context,
    title: 'Contrat signé',
    fileName: 'bail-${lease.reference}-signe',
    load: () => media.document(service.filePath(organization, fileId)),
  );
}

Future<void> openLeaseContract(
  BuildContext context, {
  required String organization,
  required Lease lease,
}) {
  final api = context.read<ApiClient>();
  final service = context.read<LeaseFollowUpService>();
  return showDocumentViewer(
    context,
    title: 'Fiche du bail',
    fileName: 'bail-${lease.reference}.pdf',
    load: () => api.fetchFile(
      service.contractPath(organization, lease.id),
      maxBytes: MediaRepository.maxDocumentBytes,
      allowedContentTypes: ApiClient.pdfContentTypes,
    ),
  );
}

Future<void> openInsuranceProof(
  BuildContext context, {
  required String organization,
  required InsuranceSubmission submission,
}) {
  final api = context.read<ApiClient>();
  final service = context.read<LeaseFollowUpService>();
  return showDocumentViewer(
    context,
    title: 'Attestation d’assurance',
    load: () => api.fetchFile(
      service.insuranceDownloadPath(organization, submission.id),
      maxBytes: MediaRepository.maxDocumentBytes,
      allowedContentTypes: null,
    ),
  );
}
