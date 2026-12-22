import '../../agency/team/models/team_enums.dart';
import '../../profiles/models/app_profile.dart';

abstract final class SpaceLabels() {
  static String subtitle(AppProfile profile) {
    final role = profile.role;
    final roleLabel = role == null ? null : MemberRole.tryParse(role)?.label;
    final count = profile.count;
    return switch (profile.kind) {
      ProfileKind.agency => ['Espace professionnel', ?roleLabel].join(' · '),
      ProfileKind.owner when profile.organization != null => [
        'Espace propriétaire',
        ?roleLabel,
      ].join(' · '),
      ProfileKind.owner =>
        count == null
            ? 'Espace propriétaire'
            : _plural(count, 'mandat', 'mandats'),
      ProfileKind.tenant =>
        count == null ? 'Espace locataire' : _plural(count, 'bail', 'baux'),
      ProfileKind.traveler => 'Rechercher et réserver',
    };
  }

  static String _plural(int count, String one, String many) =>
      '$count ${count > 1 ? many : one}';
}
