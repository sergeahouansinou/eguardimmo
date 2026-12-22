import '../../shared/planche/planche.dart';
import '../models/equipment.dart';

PlancheTone equipmentStatusTone(EquipmentStatus status) => switch (status) {
  EquipmentStatus.operational => PlancheTone.ok,
  EquipmentStatus.needsMaintenance => PlancheTone.warning,
  EquipmentStatus.underRepair => PlancheTone.danger,
  EquipmentStatus.outOfService => PlancheTone.neutral,
};

PlancheBadge equipmentStatusBadge(EquipmentStatus status) =>
    PlancheBadge(label: status.label, tone: equipmentStatusTone(status));

PlancheBadge equipmentCategoryBadge(EquipmentCategory category) =>
    PlancheBadge(label: category.label);
