enum RegistrationProfile(
  final String apiValue,
  final String label,
  final String hint,
) {
  individualLandlord('individual_landlord', 'Propriétaire', 'Particulier'),
  agency('agency', 'Agence', 'Professionnel'),
  traveler('traveler', 'Voyageur', 'Séjours'),
  tenant('tenant', 'Locataire', 'Sur invitation');

  bool get inviteOnly => this == RegistrationProfile.tenant;
}
