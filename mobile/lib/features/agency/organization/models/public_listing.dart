import '../../../../core/utils/json_reader.dart';

class const PublicListing({
  required final bool listed,
  required final bool showPhone,
  required final bool showEmail,
}) {
  factory PublicListing.fromJson(Map<String, Object?> json) => PublicListing(
    listed: Json.boolean(json, 'listed'),
    showPhone: Json.boolean(json, 'show_phone'),
    showEmail: Json.boolean(json, 'show_email'),
  );

  PublicListing withListed(bool value) =>
      PublicListing(listed: value, showPhone: showPhone, showEmail: showEmail);
}
