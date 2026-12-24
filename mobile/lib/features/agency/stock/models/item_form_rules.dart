import '../../../../core/utils/amount_input.dart';
import '../../../../core/utils/formatters.dart';
import 'stock_category.dart';
import 'stock_drafts.dart';

class const ItemFormProblems({
  final String? name,
  final String? range,
  final String? cost,
  final String? location,
  final String? notes,
}) {
  bool get any =>
      name != null ||
      range != null ||
      cost != null ||
      location != null ||
      notes != null;
}

/// Saisies brutes du formulaire article et règles que le serveur rejouera.
class const ItemFormInput({
  required final String name,
  required final String minimum,
  required final String maximum,
  required final String cost,
  required final String location,
  required final String notes,
  required final String currency,
}) {
  static const maxQuantity = 1000000;
  static const maxCostMinor = 1000000000;
  static const nameLimit = 120;
  static const locationLimit = 120;
  static const notesLimit = 1000;

  static final _integer = RegExp(r'^\d+$');

  int? get _min => _quantity(minimum);

  int? get _max => _quantity(maximum);

  int? get _costMinor =>
      cost.trim().isEmpty ? 0 : AmountInput.parseMinor(cost.trim(), currency);

  static int? _quantity(String text) {
    final value = text.trim();
    if (!_integer.hasMatch(value) || value.length > 8) return null;
    final parsed = int.parse(value);
    return parsed > maxQuantity ? null : parsed;
  }

  int get missing => name.trim().isEmpty ? 1 : 0;

  ItemFormProblems problems() {
    final low = _min;
    final high = _max;
    final minimumBad = minimum.trim().isNotEmpty && low == null;
    final maximumBad = maximum.trim().isNotEmpty && high == null;
    final cents = _costMinor;
    return ItemFormProblems(
      name: name.trim().isEmpty
          ? 'Ce champ est requis'
          : name.trim().length > nameLimit
          ? '$nameLimit caractères maximum'
          : null,
      range: minimumBad || maximumBad
          ? 'Les seuils sont des nombres entiers'
          : low != null && high != null && low > high
          ? 'Le seuil minimum dépasse le stock maximum'
          : null,
      cost: cents == null || cents > maxCostMinor
          ? Formatters.decimalsFor(currency) == 0
                ? 'Coût invalide : nombre entier'
                : 'Coût invalide : deux décimales au plus'
          : null,
      location: location.trim().length > locationLimit
          ? '$locationLimit caractères maximum'
          : null,
      notes: notes.trim().length > notesLimit
          ? '$notesLimit caractères maximum'
          : null,
    );
  }

  ItemDraft draft({
    required StockCategory category,
    required String unit,
    required String? supplierId,
    required String? propertyId,
  }) => ItemDraft(
    name: name.trim(),
    category: category,
    unit: unit,
    minQuantity: _min ?? 0,
    maxQuantity: _max,
    unitCostMinor: _costMinor ?? 0,
    supplierId: supplierId,
    propertyId: propertyId,
    location: location.trim().isEmpty ? null : location.trim(),
    notes: notes.trim().isEmpty ? null : notes.trim(),
  );
}
