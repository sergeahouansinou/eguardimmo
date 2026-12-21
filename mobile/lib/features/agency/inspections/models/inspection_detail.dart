import 'inspection.dart';
import 'inspection_remark.dart';
import 'inspection_row.dart';

/// Fiche d'un état des lieux : la ressource, son contexte (bail, locataires,
/// lot) lu dans la liste transversale, l'état de sens opposé du même bail
/// pour la comparaison, et les remarques du locataire.
class const InspectionDetail({
  required final Inspection inspection,
  required final InspectionRow? context,
  required final List<InspectionRow> leaseInspections,
  required final Inspection? counterpart,
  required final List<InspectionRemark> remarks,
}) {
  InspectionRow? get counterpartRow {
    final other = counterpart;
    if (other == null) return null;
    for (final row in leaseInspections) {
      if (row.id == other.id) return row;
    }
    return null;
  }

  int get openRemarks => remarks.where((remark) => remark.isOpen).length;

  /// Le contrepoint d'une sortie est l'entrée la plus récente qui la précède
  /// (à défaut la plus récente) ; celui d'une entrée, la sortie la plus
  /// récente du bail.
  static InspectionRow? pickCounterpart(
    Inspection inspection,
    List<InspectionRow> siblings,
  ) {
    final wanted = inspection.kind == InspectionKind.entry
        ? InspectionKind.exit
        : InspectionKind.entry;
    final candidates = siblings.where((row) => row.kind == wanted).toList()
      ..sort((a, b) => b.performedOn.compareTo(a.performedOn));
    if (candidates.isEmpty) return null;
    if (inspection.kind == InspectionKind.exit) {
      for (final row in candidates) {
        if (!row.performedOn.isAfter(inspection.performedOn)) return row;
      }
    }
    return candidates.first;
  }
}
