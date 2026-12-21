import '../../../../core/media/media_paths.dart';
import '../../../../core/utils/json_reader.dart';

/// Organisation telle que la sert `GET /org/{organisation}` : le nom, le pays
/// et la devise sont fixés à la création ; seuls le fuseau et l'exigence de
/// double authentification se modifient.
class const Organization({
  required final String id,
  required final String kind,
  required final String name,
  required final String country,
  required final String currency,
  required final String timezone,
  required final bool twoFactorRequired,
  final String? logoUrl,
}) {
  factory Organization.fromJson(Map<String, Object?> json) => Organization(
    id: Json.string(json, 'id'),
    kind: Json.string(json, 'kind'),
    name: Json.string(json, 'name'),
    country: Json.string(json, 'country'),
    currency: Json.string(json, 'currency'),
    timezone: Json.string(json, 'timezone'),
    twoFactorRequired: Json.boolean(json, 'two_factor_required'),
    logoUrl: Json.stringOrNull(json, 'logo_url'),
  );

  String? get logoVersion => MediaPaths.logoVersionOf(logoUrl);
}
