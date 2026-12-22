import '../../../../../core/models/address.dart';
import '../../../../../core/utils/json_reader.dart';

class const DetailTenant({
  required final String id,
  required final String name,
  final String? phone,
  final String? email,
}) {
  factory DetailTenant.fromJson(Map<String, Object?> json) => DetailTenant(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    phone: SupplierContact._clean(Json.stringOrNull(json, 'phone')),
    email: SupplierContact._clean(Json.stringOrNull(json, 'email')),
  );
}

class const SupplierContact({
  required final String name,
  final String? phone,
  final String? email,
}) {
  factory SupplierContact.fromJson(Map<String, Object?> json) =>
      SupplierContact(
        name: Json.string(json, 'name'),
        phone: _clean(Json.stringOrNull(json, 'phone')),
        email: _clean(Json.stringOrNull(json, 'email')),
      );

  static String? _clean(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
}

class const InterventionPlace({
  required final Address address,
  required final String country,
}) {
  static InterventionPlace? fromJsonOrNull(
    Map<String, Object?> json,
    String key,
  ) {
    final child = Json.childOrNull(json, key);
    if (child == null) return null;
    return InterventionPlace(
      address: Address.fromJson(child),
      country: Json.string(child, 'country'),
    );
  }
}

class const InterventionEquipment({
  required final String id,
  required final String reference,
  required final String name,
  required final String category,
}) {
  static InterventionEquipment? fromJsonOrNull(
    Map<String, Object?> json,
    String key,
  ) {
    final child = Json.childOrNull(json, key);
    if (child == null) return null;
    return InterventionEquipment(
      id: Json.string(child, 'id'),
      reference: Json.string(child, 'reference'),
      name: Json.string(child, 'name'),
      category: Json.string(child, 'category'),
    );
  }
}

class const ChecklistItem({
  required final String id,
  required final String label,
  required final bool done,
}) {
  factory ChecklistItem.fromJson(Map<String, Object?> json) => ChecklistItem(
    id: Json.string(json, 'id'),
    label: Json.string(json, 'label'),
    done: Json.boolean(json, 'done'),
  );

  ChecklistItem withDone(bool value) =>
      ChecklistItem(id: id, label: label, done: value);
}
