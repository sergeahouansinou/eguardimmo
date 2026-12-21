import 'certificate_subject.dart';

/// Arguments de `RouteName.agencyCertificateNew` pour une création
/// pré-remplie (type attendu, objet connu). Sans argument : formulaire vide ;
/// avec `ResourceArgs(id)` : renouvellement de la pièce.
class const NewCertificateArgs({
  final String? typeId,
  final CertificateSubject? subject,
}) {}
