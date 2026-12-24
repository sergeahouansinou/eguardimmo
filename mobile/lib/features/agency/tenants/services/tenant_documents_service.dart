import '../../../../core/services/attachment_picker.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../documents/models/deposit_models.dart';
import '../../documents/models/document_file_rules.dart';
import '../../documents/models/document_kinds.dart';
import '../../documents/models/library_document.dart';
import '../../documents/services/agency_documents_service.dart';

/// Pièces d'un locataire dans la bibliothèque de documents de l'agence : le
/// rattachement est la fiche (sujet « party »), la pièce d'identité se
/// reconnaît à son nom.
class const TenantDocumentsService(final AgencyDocumentsService _documents) {
  static const identityName = 'Pièce d’identité';

  static bool isIdentity(LibraryDocument document) =>
      document.file.name.startsWith(identityName);

  Future<List<LibraryDocument>> list(String organization, String party) async =>
      (await _documents.library(
        organization,
        subject: DocumentSubject(typeKey: SubjectType.party.key, id: party),
      )).items;

  Future<LibraryDocument> deposit(
    String organization,
    String party,
    PickedAttachment file, {
    bool identity = false,
  }) {
    final problem = DocumentFileRules.problem(file.bytes);
    final format = DocumentFileRules.formatOf(file.bytes);
    if (problem != null || format == null) {
      throw FileRejectedException(problem ?? DocumentFileRules.unsupported);
    }
    return _documents.deposit(
      organization,
      DepositCommand(
        bytes: file.bytes,
        fileName: DocumentFileRules.nameWithExtension(file.name, format),
        format: format,
        kind: LibraryKind.other,
        subject: DocumentSubject(typeKey: SubjectType.party.key, id: party),
        displayName: identity
            ? '$identityName.${format.extension}'
            : DocumentFileRules.nameWithExtension(file.name, format),
      ),
    );
  }

  Future<void> archive(String organization, String id) async {
    await _documents.archive(organization, id);
  }

  String downloadPath(String organization, LibraryDocument document) =>
      AgencyDocumentsService.downloadPath(organization, document.file.id);
}
