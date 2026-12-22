import 'equipment.dart';

enum EquipmentActionTone() {
  warning,
  danger,
  accent,
}

/// Changements d'état proposés selon l'état courant ; le serveur reste maître
/// des transitions autorisées.
enum EquipmentAction(
  final EquipmentStatus target,
  final String label,
  final String message,
  final EquipmentActionTone tone,
) {
  toMaintenance(
    EquipmentStatus.needsMaintenance,
    'Marquer « À maintenir »',
    'Marquer cet équipement comme nécessitant une maintenance ?',
    EquipmentActionTone.warning,
  ),
  toRepair(
    EquipmentStatus.underRepair,
    'Mettre en réparation',
    'Mettre cet équipement en réparation ?',
    EquipmentActionTone.danger,
  ),
  toOperational(
    EquipmentStatus.operational,
    'Marquer opérationnel',
    'Remettre cet équipement en service ?',
    EquipmentActionTone.accent,
  ),
  repairDone(
    EquipmentStatus.operational,
    'Réparation terminée',
    'Marquer la réparation comme terminée ?',
    EquipmentActionTone.accent,
  ),
  toOutOfService(
    EquipmentStatus.outOfService,
    'Mettre hors service',
    'Mettre cet équipement hors service ?',
    EquipmentActionTone.danger,
  ),
  backInService(
    EquipmentStatus.operational,
    'Remettre en service',
    'Remettre cet équipement en service ?',
    EquipmentActionTone.accent,
  );

  static List<EquipmentAction> forStatus(EquipmentStatus status) =>
      switch (status) {
        EquipmentStatus.operational => const [toMaintenance],
        EquipmentStatus.needsMaintenance => const [toRepair, toOperational],
        EquipmentStatus.underRepair => const [repairDone, toOutOfService],
        EquipmentStatus.outOfService => const [backInService],
      };
}
