import '../../agency/team/models/team_enums.dart';
import '../../profiles/models/app_profile.dart';

/// Libellés de la feuille « Espaces de travail » (maquette 54).
abstract final class WorkspaceLabels() {
  static String subtitle(AppProfile profile) {
    final count = profile.count;
    return switch (profile.kind) {
      ProfileKind.traveler => 'Annonces, favoris, réservations',
      ProfileKind.tenant =>
        count == null ? 'Espace locataire' : _plural(count, 'bail', 'baux'),
      ProfileKind.owner when profile.organization != null =>
        _place(profile) ?? 'Espace propriétaire',
      ProfileKind.owner =>
        count == null
            ? 'Espace propriétaire'
            : _plural(count, 'mandat', 'mandats'),
      ProfileKind.agency => _place(profile) ?? 'Espace professionnel',
    };
  }

  /// Étiquette de rôle : le rôle dans l'organisation, sinon le type d'espace.
  static String badge(AppProfile profile) {
    final role = profile.role;
    final roleLabel = role == null ? null : MemberRole.tryParse(role)?.label;
    return profile.organization == null
        ? profile.kind.title
        : roleLabel ?? profile.kind.title;
  }

  /// `12 rue de la République, 94450 Limeil-Brévannes` → `Limeil-Brévannes`.
  static String? city(String? address) {
    if (address == null) return null;
    final last = address.split(',').last.trim();
    final city = last.replaceFirst(RegExp(r'^\d{5}\s*'), '').trim();
    return city.isEmpty ? null : city;
  }

  static String? _place(AppProfile profile) => city(profile.address);

  static String _plural(int count, String one, String many) =>
      '$count ${count > 1 ? many : one}';
}
