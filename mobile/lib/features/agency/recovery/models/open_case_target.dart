/// Bail d'un locataire pour lequel un dossier de recouvrement s'ouvre.
class const OpenCaseTarget(final String partyId, final String leaseId) {
  @override
  bool operator ==(Object other) =>
      other is OpenCaseTarget &&
      other.partyId == partyId &&
      other.leaseId == leaseId;

  @override
  int get hashCode => Object.hash(partyId, leaseId);
}
