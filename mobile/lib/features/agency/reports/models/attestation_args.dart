import 'attestation.dart';

/// Argument de `RouteName.agencyAttestations` pour ouvrir l'écran avec un
/// bail prérempli (depuis une fiche de bail). `ResourceArgs(leaseId)` est
/// aussi accepté ; sans argument, l'écran démarre sans bail choisi.
class const AttestationArgs(
  final String leaseId, {
  final AttestationType? type,
}) {
  static final RegExp _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  bool get isValid => _uuid.hasMatch(leaseId);
}
