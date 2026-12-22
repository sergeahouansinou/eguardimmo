import '../../../../core/utils/formatters.dart';
import 'equipment.dart';

class const EquipmentDraft({
  required final String propertyId,
  required final String name,
  final String? unitId,
  final String brand = '',
  final String model = '',
  final String serialNumber = '',
  final EquipmentCategory? category,
  final DateTime? installedOn,
  final DateTime? warrantyEndsOn,
  final String notes = '',
}) {
  Map<String, Object?> toJson() => {
    'property_id': propertyId,
    'unit_id': ?unitId,
    'name': name.trim(),
    if (brand.trim().isNotEmpty) 'brand': brand.trim(),
    if (model.trim().isNotEmpty) 'model': model.trim(),
    if (serialNumber.trim().isNotEmpty) 'serial_number': serialNumber.trim(),
    'category': ?category?.key,
    if (installedOn case final day?) 'installed_on': Formatters.isoDate(day),
    if (warrantyEndsOn case final day?)
      'warranty_ends_on': Formatters.isoDate(day),
    if (notes.trim().isNotEmpty) 'notes': notes.trim(),
  };

  String get fingerprint => toJson().toString();
}
