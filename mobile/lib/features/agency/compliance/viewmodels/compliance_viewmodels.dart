import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/certificate.dart';
import '../models/certificate_subject.dart';
import '../models/compliance_access.dart';
import '../models/compliance_overview.dart';
import '../models/subject_option.dart';
import '../services/compliance_service.dart';
import '../services/subject_lookup_service.dart';

class ComplianceViewModel(
  final ComplianceService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<ComplianceOverview> {
  @override
  Future<ComplianceOverview> fetch() async {
    final summary = _service.summary(organization);
    final certificates = _service.certificates(organization);
    final types = _service.types(organization);
    await Future.wait<Object?>([summary, certificates, types]);
    return ComplianceOverview(
      summary: await summary,
      certificates: await certificates,
      types: await types,
    );
  }
}

class ComplianceAccessViewModel(
  final ComplianceService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<ComplianceAccess> {
  @override
  Future<ComplianceAccess> fetch() => _service.access(organization);
}

class const CertificateDetail({
  required final Certificate certificate,
  required final List<Certificate> history,
}) {}

class CertificateDetailViewModel(
  final ComplianceService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<CertificateDetail> {
  @override
  Future<CertificateDetail> fetch() async {
    final certificate = _service.certificate(organization, id);
    final history = _service.history(organization, id);
    await Future.wait<Object?>([certificate, history]);
    return CertificateDetail(
      certificate: await certificate,
      history: await history,
    );
  }
}

/// Nom d'un objet de pièce, résolu à la demande (une requête par objet, mise
/// en cache) : seules les lignes affichées déclenchent une lecture. Un échec
/// laisse le libellé générique (« Bail ») et est journalisé, jamais présenté
/// comme un objet absent.
class SubjectLabelResolver(
  final SubjectLookupService _service,
  final String organization, {
  final AppLogger _logger = const AppLogger(),
}) {
  final Map<CertificateSubject, Future<SubjectOption?>> _cache = {};

  Future<SubjectOption?> resolve(CertificateSubject subject) =>
      _cache[subject] ??= _load(subject);

  Future<SubjectOption?> _load(CertificateSubject subject) async {
    if (subject.kind == SubjectKind.organization) {
      return SubjectOption.organization(organization);
    }
    if (!subject.kind.selectable) return null;
    try {
      return await _service.describe(organization, subject);
    } on Exception catch (error) {
      _logger.warning('Objet de pièce illisible', error: error);
      return null;
    }
  }
}
