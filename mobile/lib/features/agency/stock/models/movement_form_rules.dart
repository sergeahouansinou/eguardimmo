import 'movement_kind.dart';
import 'stock_drafts.dart';
import 'stock_item.dart';

class const MovementFormProblems({
  final String? item,
  final String? quantity,
  final String? reason,
  final String? notes,
}) {
  bool get any =>
      item != null || quantity != null || reason != null || notes != null;
}

/// Saisies brutes du formulaire de mouvement et règles que le serveur
/// rejouera (le stock fait foi côté serveur, ici on prévient seulement).
class const MovementFormInput({
  required final MovementKind kind,
  required final StockItem? item,
  required final String quantity,
  required final String reason,
  required final String notes,
}) {
  static const maxQuantity = 1000000;
  static const reasonLimit = 160;
  static const notesLimit = 1000;

  static final _integer = RegExp(r'^\d+$');

  int? get parsedQuantity {
    final text = quantity.trim();
    if (!_integer.hasMatch(text) || text.length > 8) return null;
    final value = int.parse(text);
    return value > maxQuantity ? null : value;
  }

  bool get _quantityAccepted {
    final value = parsedQuantity;
    return value != null && (value > 0 || (kind.isAbsolute && value == 0));
  }

  int get missing => (item == null ? 1 : 0) + (quantity.trim().isEmpty ? 1 : 0);

  /// Stock attendu après l'opération, sans présumer d'un refus du serveur.
  int? get next {
    final current = item?.quantity;
    final value = parsedQuantity;
    if (current == null || value == null || !_quantityAccepted) return null;
    if (value == 0 && !kind.isAbsolute) return null;
    final result = kind.isAbsolute ? value : current + kind.sign * value;
    return result < 0 ? null : result;
  }

  MovementFormProblems problems() {
    final value = parsedQuantity;
    final current = item?.quantity;
    final String? quantityProblem;
    if (quantity.trim().isEmpty) {
      quantityProblem = 'Quantité requise';
    } else if (!_quantityAccepted) {
      quantityProblem = 'Quantité invalide';
    } else if (kind.removesStock &&
        current != null &&
        value != null &&
        value > current) {
      quantityProblem = 'Stock insuffisant';
    } else {
      quantityProblem = null;
    }
    return MovementFormProblems(
      item: item == null ? 'Article requis' : null,
      quantity: quantityProblem,
      reason: reason.trim().length > reasonLimit
          ? '$reasonLimit caractères maximum'
          : null,
      notes: notes.trim().length > notesLimit
          ? '$notesLimit caractères maximum'
          : null,
    );
  }

  MovementDraft? draft({required String? propertyId}) {
    final target = item;
    final value = parsedQuantity;
    if (target == null || value == null) return null;
    return MovementDraft(
      itemId: target.id,
      kind: kind,
      quantity: value,
      propertyId: propertyId,
      reason: reason.trim().isEmpty ? null : reason.trim(),
      notes: notes.trim().isEmpty ? null : notes.trim(),
    );
  }
}
