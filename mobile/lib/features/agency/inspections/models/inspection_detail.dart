import 'dart:typed_data';

import 'inspection.dart';
import 'inspection_element.dart';
import 'inspection_remark.dart';
import 'inspection_row.dart';

/// Fiche d'un état des lieux : la ressource et son contexte (bail, locataires,
/// lot) lu dans la liste transversale.
class const InspectionDetail({
  required final Inspection inspection,
  required final InspectionRow? context,
}) {
  String get title => context?.title ?? inspection.reference;

  List<InspectionElement> elementsOf(ElementCondition? condition) => [
    for (final element in inspection.elements)
      if (condition == null || element.condition == condition) element,
  ];

  int count(ElementCondition? condition) => condition == null
      ? inspection.elements.length
      : inspection.elements.where((e) => e.condition == condition).length;
}

/// Contenu de l'écran Rapport : le PDF (serveur, ou aperçu rédigé sur
/// l'appareil tant que l'état est en cours), les remarques et les délais.
class const InspectionReport({
  required final Inspection inspection,
  required final InspectionRow? context,
  required final Uint8List pdf,
  required final bool preview,
  required final int? pageCount,
  required final List<InspectionRemark> remarks,
  required final DateTime? leaseStart,
}) {
  String get title => context?.title ?? inspection.reference;

  String get fileName => '${inspection.reference}.pdf';

  int get openRemarks => remarks.where((remark) => remark.isOpen).length;

  DateTime get complementUntil =>
      inspection.performedOn.add(const Duration(days: 10));

  DateTime? get heatingUntil {
    final start = leaseStart;
    if (start == null) return null;
    final total = start.month - 1 + 13;
    final day = start.day;
    final shifted = DateTime(start.year + total ~/ 12, total % 12 + 1, 1);
    final last = DateTime(shifted.year, shifted.month + 1, 0).day;
    return DateTime(shifted.year, shifted.month, (day > last ? last : day) - 1);
  }
}
