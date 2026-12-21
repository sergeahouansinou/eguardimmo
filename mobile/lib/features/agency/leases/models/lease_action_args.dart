import '../../../../core/routes/route_args.dart';
import '../../shared/lookup_models.dart';

enum LeaseActionKind(final String title, final bool needsTarget) {
  sign('Signer le bail', false),
  cancel('Annuler le brouillon', false),
  archive('Archiver le bail', false),
  restore('Restaurer le bail', false),
  duplicate('Dupliquer le bail', false),
  revision('Réviser le loyer', false),
  amendment('Avenant au bail', false),
  correction('Corriger un montant', false),
  notice('Enregistrer un préavis', false),
  terminate('Résilier le bail', false),
  renew('Renouveler le bail', false),
  addParty('Ajouter une partie', false),
  endParty('Mettre fin à une partie', true),
  addUnit('Ajouter un lot', false),
  endUnit('Retirer un lot', true),
  acknowledgeNotice('Accuser réception du congé', true),
  acceptInsurance('Accepter l’attestation', true),
  rejectInsurance('Refuser l’attestation', true),
  shareDocument('Partager une pièce', false),
}

class const LeaseActionArgs({
  required final LeaseActionKind kind,
  required final String leaseId,
  final String? targetId,
  final String? noticeRequestId,
}) {
  bool get isValid =>
      ResourceArgs(leaseId).isValid &&
      (!kind.needsTarget ||
          (targetId != null && ResourceArgs(targetId!).isValid)) &&
      (noticeRequestId == null || ResourceArgs(noticeRequestId!).isValid);
}

class const LeaseFormArgs({final String? leaseId, final UnitOption? unit}) {
  bool get isValid => leaseId == null || ResourceArgs(leaseId!).isValid;
}
