import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/supplier_certificate.dart';
import '../services/document_file_picker.dart';
import '../services/supplier_documents_service.dart';
import 'parallel_reads.dart';

class const SupplierDocuments({
  required final List<SupplierCertificate> certificates,
  required final List<CertificateType> types,
}) {
  CertificateType? typeOf(SupplierCertificate certificate) {
    for (final type in types) {
      if (type.id == certificate.typeId) return type;
    }
    return null;
  }
}

class SupplierDocumentsViewModel(
  final SupplierDocumentsService _service,
  final String organization,
  final String partyId, {
  super.logger,
}) extends AsyncViewModel<SupplierDocuments>
    with IdempotentWrites<SupplierDocuments> {
  String? _uploadedFor;
  String? _uploadedId;

  @override
  Future<SupplierDocuments> fetch() async {
    final (certificates, types) = await readBoth(
      _service.certificates(organization, partyId),
      _service.types(organization),
    );
    return SupplierDocuments(certificates: certificates, types: types);
  }

  Future<WriteResult> add(
    String typeId,
    CertificateInput input,
    PickedDocument? file,
  ) => _save(
    'add|$typeId|${_fingerprint(input, file)}',
    file,
    (fileId) => _service.create(
      organization,
      partyId,
      typeId,
      CertificateInput(
        issuedOn: input.issuedOn,
        reference: input.reference,
        expiresOn: input.expiresOn,
        storedFileId: fileId,
      ),
    ),
  );

  Future<WriteResult> renew(
    SupplierCertificate certificate,
    CertificateInput input,
    PickedDocument? file,
  ) => _save(
    'renew|${certificate.id}|${_fingerprint(input, file)}',
    file,
    (fileId) => _service.renew(
      organization,
      certificate.id,
      CertificateInput(
        issuedOn: input.issuedOn,
        reference: input.reference,
        expiresOn: input.expiresOn,
        storedFileId: fileId,
      ),
    ),
  );

  /// Le fichier n'est déposé qu'une fois par demande : si l'enregistrement de
  /// la pièce échoue ensuite, le renvoi réutilise le fichier déjà déposé au
  /// lieu d'en créer un second.
  Future<WriteResult> _save(
    String fingerprint,
    PickedDocument? file,
    Future<SupplierCertificate> Function(String? fileId) record,
  ) async {
    final result = await write(fingerprint, (_) async {
      String? fileId;
      if (file != null) {
        if (_uploadedFor != fingerprint || _uploadedId == null) {
          _uploadedId = (await _service.upload(
            organization,
            partyId,
            file.bytes,
            fileName: file.name,
            mimeType: file.mimeType,
          )).id;
          _uploadedFor = fingerprint;
        }
        fileId = _uploadedId;
      }
      await record(fileId);
      _uploadedFor = null;
      _uploadedId = null;
    });
    final uncertain = result is WriteRefused && (result.status ?? 500) >= 500;
    if (result is WriteDone || uncertain) await load();
    return result;
  }

  String _fingerprint(CertificateInput input, PickedDocument? file) =>
      '${input.issuedOn}|${input.expiresOn}|${input.reference}|'
      '${file?.name}|${file?.bytes.length}';
}
