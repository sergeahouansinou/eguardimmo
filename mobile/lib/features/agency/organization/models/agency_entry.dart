import '../../../../core/media/media_paths.dart';
import '../../../../core/utils/json_reader.dart';
import '../../team/models/team_enums.dart';
import 'agency_kind.dart';

/// Une organisation de la personne, telle que la sert `GET /me/profiles`
/// (espace `organization`) : ni le pays, ni la visibilité publique (voir
/// `public-profile`), ni une suspension.
class const AgencyEntry({
  required final String id,
  required final String name,
  required final AgencyKind kind,
  required final MemberRole role,
  required final String? address,
  required final String? logoVersion,
}) {
  factory AgencyEntry.fromProfile({
    required String label,
    required Map<String, Object?> meta,
    required AgencyKind kind,
  }) => AgencyEntry(
    id: Json.string(meta, 'organization'),
    name: label,
    kind: kind,
    role: MemberRole.parse(Json.string(meta, 'role')),
    address: Json.stringOrNull(meta, 'address'),
    logoVersion: MediaPaths.logoVersionOf(Json.stringOrNull(meta, 'logo')),
  );

  bool get canEdit => role == MemberRole.owner || role == MemberRole.admin;
}
