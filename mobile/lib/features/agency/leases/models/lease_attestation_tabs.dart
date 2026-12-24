import '../../../../core/models/money.dart';
import 'lease_attestation.dart';
import 'lease_detail.dart';
import 'lease_enums.dart';

/// Les six onglets de la maquette. Seuls Résidence et Loyer à jour sont
/// délivrés par le serveur ; les autres restent des onglets « indisponible ».
enum AttestationTab(final String label, final AttestationKind? kind) {
  residence('Résidence', AttestationKind.residence),
  rent('Loyer à jour', AttestationKind.rent),
  situation('Situation locative', null),
  endOfLease('Fin de bail', null),
  keys('Remise des clés', null),
  deposit('Dépôt', null);

  static AttestationTab at(int index) =>
      index >= 0 && index < values.length ? values[index] : residence;

  /// Raison pour laquelle l'attestation ne peut pas être délivrée, ou null.
  String? unavailable(Lease lease, Money? balance) => switch (this) {
    residence =>
      lease.isSigned &&
              (lease.phase == LeasePhase.running ||
                  lease.phase == LeasePhase.notice)
          ? null
          : 'L’attestation de résidence est émise pour un locataire présent '
                'dans un bail signé et en cours.',
    rent =>
      balance == null
          ? 'Le solde du locataire n’a pas pu être vérifié pour le moment.'
          : balance.minor > 0
          ? 'Le locataire a un solde dû de ${balance.text}. L’attestation est '
                'émise une fois les loyers soldés.'
          : null,
    situation => 'Ce type d’attestation n’est pas encore délivré.',
    endOfLease =>
      lease.phase == LeasePhase.ended
          ? 'Ce type d’attestation n’est pas encore délivré.'
          : 'Disponible une fois le locataire sorti du logement.',
    keys => 'Disponible après l’enregistrement de la remise des clés.',
    deposit => 'Disponible après la restitution du dépôt de garantie.',
  };
}
