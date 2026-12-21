import '../../../../core/utils/json_reader.dart';
import 'campaign.dart';

class const AudienceBuilding({
  required final String id,
  required final String name,
  required final int count,
  required final int withoutEmail,
}) {
  factory AudienceBuilding.fromJson(Map<String, Object?> json) =>
      AudienceBuilding(
        id: Json.string(json, 'id'),
        name: Json.string(json, 'name'),
        count: Json.integer(json, 'count'),
        withoutEmail: Json.integer(json, 'without_email'),
      );
}

class const AudienceOption({
  required final CampaignAudience audience,
  required final String label,
  required final String detail,
  required final int count,
  required final int withoutEmail,
  required final List<AudienceBuilding> buildings,
}) {
  factory AudienceOption.fromJson(Map<String, Object?> json) => AudienceOption(
    audience: CampaignAudience.parse(Json.string(json, 'audience')),
    label: Json.string(json, 'label'),
    detail: Json.string(json, 'detail'),
    count: Json.integer(json, 'count'),
    withoutEmail: Json.integer(json, 'without_email'),
    buildings: [
      for (final entry in Json.list(json['buildings'], 'immeubles'))
        AudienceBuilding.fromJson(Json.object(entry, 'immeuble')),
    ],
  );

  int recipientsFor(Set<String> buildingIds) => buildingIds.isEmpty
      ? count
      : buildings
            .where((building) => buildingIds.contains(building.id))
            .fold(0, (total, building) => total + building.count);

  int withoutEmailFor(Set<String> buildingIds) => buildingIds.isEmpty
      ? withoutEmail
      : buildings
            .where((building) => buildingIds.contains(building.id))
            .fold(0, (total, building) => total + building.withoutEmail);
}
