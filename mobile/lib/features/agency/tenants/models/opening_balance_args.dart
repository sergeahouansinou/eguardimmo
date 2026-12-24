import '../../../../core/routes/route_args.dart';

/// Argument de l'écran de solde d'ouverture : le locataire et le bail repris.
class const OpeningBalanceArgs({
  required final String partyId,
  required final String leaseId,
}) {
  bool get isValid =>
      ResourceArgs(partyId).isValid && ResourceArgs(leaseId).isValid;

  @override
  bool operator ==(Object other) =>
      other is OpeningBalanceArgs &&
      other.partyId == partyId &&
      other.leaseId == leaseId;

  @override
  int get hashCode => Object.hash(partyId, leaseId);
}
