import '../../../../core/state/async_view_model.dart';
import '../models/certificate.dart';
import '../models/certificate_subject.dart';
import '../models/certificate_type.dart';
import '../models/compliance_args.dart';
import '../models/subject_option.dart';
import '../services/compliance_service.dart';
import 'compliance_viewmodels.dart';

/// Ce qu'il faut lire avant d'ouvrir le formulaire : les types du référentiel
/// et, pour un renouvellement, la pièce remplacée avec son objet et son
/// émetteur.
class const CertificateFormSeed({
  required final List<CertificateType> types,
  final Certificate? renewing,
  final SubjectOption? subject,
  final SubjectOption? issuer,
  final String? typeId,
}) {}

class CertificateFormSeedViewModel(
  final ComplianceService _service,
  final SubjectLabelResolver _labels,
  final String organization, {
  final String? renewingId,
  final NewCertificateArgs? preset,
  super.logger,
}) extends AsyncViewModel<CertificateFormSeed> {
  @override
  Future<CertificateFormSeed> fetch() async {
    final types = await _service.types(organization);
    final id = renewingId;
    if (id != null) {
      final certificate = await _service.certificate(organization, id);
      final issuer = certificate.issuer;
      return CertificateFormSeed(
        types: types,
        renewing: certificate,
        subject:
            await _labels.resolve(certificate.subject) ??
            SubjectOption(subject: certificate.subject, title: ''),
        issuer: issuer == null
            ? null
            : SubjectOption(
                subject: CertificateSubject(SubjectKind.party, issuer.id),
                title: issuer.name ?? 'Tiers sans nom',
              ),
      );
    }
    final subject = preset?.subject;
    return CertificateFormSeed(
      types: types,
      subject: subject == null ? null : await _labels.resolve(subject),
      typeId: preset?.typeId,
    );
  }
}
