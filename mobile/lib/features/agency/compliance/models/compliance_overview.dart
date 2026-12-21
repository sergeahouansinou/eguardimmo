import 'certificate.dart';
import 'certificate_state.dart';
import 'certificate_subject.dart';
import 'certificate_summary.dart';
import 'certificate_type.dart';

/// Obligation d'agence suivie sur le tableau de conformité : le sens du type
/// de pièce (référentiel) et l'état de sa couverture, calculé comme le fait
/// le serveur pour les autres modules (une pièce échue ne couvre plus).
class const ExpectedPiece({
  required final CertificateType type,
  required final CoverageState coverage,
  final Certificate? certificate,
}) {}

class const ComplianceOverview({
  required final CertificateSummary summary,
  required final List<Certificate> certificates,
  required final List<CertificateType> types,
}) {
  static const agencySemantics = [
    'professional_card',
    'financial_guarantee',
    'professional_liability',
  ];

  CertificateType? typeOf(String id) {
    for (final type in types) {
      if (type.id == id) return type;
    }
    return null;
  }

  List<ExpectedPiece> expectedPieces(String organization) {
    final own = CertificateSubject(SubjectKind.organization, organization);
    return [
      for (final semantic in agencySemantics)
        if (types.where((t) => t.semanticKey == semantic).firstOrNull
            case final type?)
          _coverageOf(
            type,
            certificates.where(
              (c) => c.subject == own && c.type.semanticKey == semantic,
            ),
          ),
    ];
  }

  static ExpectedPiece _coverageOf(
    CertificateType type,
    Iterable<Certificate> pieces,
  ) {
    final usable = [
      for (final piece in pieces)
        if (piece.state != CertificateState.expired) piece,
    ]..sort((a, b) => _latest(b).compareTo(_latest(a)));
    final valid = usable.where((p) => p.state == CertificateState.valid);
    final best = valid.isNotEmpty ? valid.first : usable.firstOrNull;
    return ExpectedPiece(
      type: type,
      certificate: best,
      coverage: switch (best?.state) {
        CertificateState.valid => CoverageState.valid,
        CertificateState.toRenew => CoverageState.expiring,
        _ => CoverageState.missing,
      },
    );
  }

  static DateTime _latest(Certificate piece) =>
      piece.expiresOn ?? DateTime(9999);
}
