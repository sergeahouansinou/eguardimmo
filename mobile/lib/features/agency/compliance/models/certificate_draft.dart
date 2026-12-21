import '../../../../core/utils/formatters.dart';
import 'certificate_subject.dart';

/// Saisie validée d'une pièce, telle que le serveur la reçoit. Le serveur
/// recalcule l'échéance par défaut, l'état et la validité des valeurs.
class const CertificateDraft({
  required final DateTime issuedOn,
  final CertificateSubject? subject,
  final String? typeId,
  final String? reference,
  final String? issuerPartyId,
  final DateTime? expiresOn,
  final Map<String, Object?> values = const {},
  final String? storedFileId,
}) {
  Map<String, Object?> toCreateJson() => {
    'subject_type': subject!.kind.key,
    'subject_id': subject!.id,
    'certificate_type_term_id': typeId,
    ..._shared(),
  };

  Map<String, Object?> toRenewJson() => _shared();

  Map<String, Object?> _shared() => {
    if (reference != null && reference!.isNotEmpty) 'reference': reference,
    'issuer_party_id': ?issuerPartyId,
    'issued_on': Formatters.isoDate(issuedOn),
    if (expiresOn case final end?) 'expires_on': Formatters.isoDate(end),
    if (values.isNotEmpty) 'values': values,
    'stored_file_id': ?storedFileId,
  };
}
