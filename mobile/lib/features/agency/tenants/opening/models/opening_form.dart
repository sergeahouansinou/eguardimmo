import '../../../../../core/utils/amount_input.dart';
import '../../../../../core/utils/formatters.dart';

enum OpeningField() {
  total,
  paid,
  date,
  note,
}

/// Saisie du solde d'ouverture et ses contrôles. Le serveur fait foi : ces
/// règles évitent seulement un aller-retour inutile.
class const OpeningForm({
  required final String currency,
  required final DateTime today,
  final String total = '',
  final String paid = '',
  final String date = '',
  final String source = '',
  final String note = '',
}) {
  static const requiredMessage = 'Champ requis.';
  static const noteMessage = 'Note limitée à 500 caractères, sans < ni >.';
  static const noteLimit = 500;

  OpeningForm copyWith({
    String? total,
    String? paid,
    String? date,
    String? source,
    String? note,
  }) => OpeningForm(
    currency: currency,
    today: today,
    total: total ?? this.total,
    paid: paid ?? this.paid,
    date: date ?? this.date,
    source: source ?? this.source,
    note: note ?? this.note,
  );

  int? get totalMinor => AmountInput.parseMinor(total, currency);

  int? get paidMinor =>
      paid.trim().isEmpty ? 0 : AmountInput.parseMinor(paid, currency);

  int? get restMinor {
    final due = totalMinor;
    final settled = paidMinor;
    if (due == null || settled == null) return null;
    return due > settled ? due - settled : 0;
  }

  DateTime? get migratedOn {
    final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(date.trim());
    if (match == null) return null;
    final year = int.parse(match.group(3)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(1)!);
    final parsed = DateTime(year, month, day);
    if (parsed.month != month || parsed.day != day) return null;
    final limit = DateTime(today.year, today.month, today.day);
    return year < 2000 || parsed.isAfter(limit) ? null : parsed;
  }

  int get missing =>
      (total.trim().isEmpty ? 1 : 0) + (date.trim().isEmpty ? 1 : 0);

  Map<OpeningField, String> get errors {
    final found = <OpeningField, String>{};
    final due = totalMinor;
    if (total.trim().isEmpty) {
      found[OpeningField.total] = requiredMessage;
    } else if (due == null || due <= 0) {
      found[OpeningField.total] = totalMessage;
    }
    final settled = paidMinor;
    if (settled == null) {
      found[OpeningField.paid] = 'Montant invalide.';
    } else if (due != null && settled > due) {
      found[OpeningField.paid] = 'Le montant payé dépasse le total dû.';
    }
    if (date.trim().isEmpty) {
      found[OpeningField.date] = requiredMessage;
    } else if (migratedOn == null) {
      found[OpeningField.date] =
          'Date invalide : entre 2000 et aujourd’hui (jj/mm/aaaa).';
    }
    if (note.length > noteLimit || RegExp('[<>]').hasMatch(note)) {
      found[OpeningField.note] = noteMessage;
    }
    return found;
  }

  String get totalMessage => Formatters.decimalsFor(currency) == 0
      ? 'Saisissez un montant supérieur à 0 (ex. 4 500).'
      : 'Saisissez un montant supérieur à 0 (ex. 4 500,00).';
}
