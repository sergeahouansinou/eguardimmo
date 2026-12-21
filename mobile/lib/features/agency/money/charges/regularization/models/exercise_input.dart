import '../../../models/amount_parser.dart';
import '../../common/models/charges_enums.dart';
import 'exercise.dart';

/// Quantité décimale saisie (jusqu'à trois décimales) convertie en
/// millièmes entiers : jamais de double.
abstract final class QuantityParser() {
  static int? parseMilli(String text) {
    final cleaned = text.replaceAll(RegExp(r'[\s\u00a0\u202f]'), '');
    final match = RegExp(r'^(\d{1,9})(?:[.,](\d{1,3}))?$').firstMatch(cleaned);
    if (match == null) return null;
    final fraction = (match.group(2) ?? '').padRight(3, '0');
    final milli = int.parse(match.group(1)!) * 1000 + int.parse(fraction);
    return milli > 0 ? milli : null;
  }

  static String format(int milli) {
    final whole = milli ~/ 1000;
    final fraction = (milli % 1000).toString().padLeft(3, '0');
    final trimmed = fraction.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.isEmpty ? '$whole' : '$whole,$trimmed';
  }
}

class const SourceDraft(final String id, {final String amountText = ''});

class const ItemDraft({
  required final String label,
  required final String rubric,
  required final String? keyId,
  required final String? unitId,
  required final List<SourceDraft> sources,
  final Map<String, String> consumptions = const {},
}) {
  factory ItemDraft.fromItem(ExerciseItem item, String currency) => ItemDraft(
    label: item.label,
    rubric: item.rubric,
    keyId: item.keyId,
    unitId: item.unitId,
    sources: [
      for (final source in item.sources)
        SourceDraft(
          source.id,
          amountText: AmountParser.format(
            source.amount.minor,
            currency: currency,
          ),
        ),
    ],
    consumptions: {
      for (final entry in item.consumptions)
        entry.unitId: QuantityParser.format(entry.quantityMilli),
    },
  );

  /// Null quand un montant ou une quantité saisis sont illisibles : la
  /// feuille de saisie les a déjà refusés.
  Map<String, Object?>? toJson(String currency, {required bool consumption}) {
    final sourcesJson = <Map<String, Object?>>[];
    for (final source in sources) {
      final text = source.amountText.trim();
      final minor = text.isEmpty
          ? null
          : AmountParser.parse(text, currency: currency);
      if (text.isNotEmpty && minor == null) return null;
      sourcesJson.add({
        'kind': SourceKind.expense.key,
        'id': source.id,
        'amount': ?minor,
      });
    }
    final consumptionsJson = <Map<String, Object?>>[];
    if (consumption) {
      for (final entry in consumptions.entries) {
        if (entry.value.trim().isEmpty) continue;
        final milli = QuantityParser.parseMilli(entry.value);
        if (milli == null) return null;
        consumptionsJson.add({'unit_id': entry.key, 'quantity_milli': milli});
      }
    }
    return {
      'label': label.trim(),
      'rubric': rubric,
      'key_id': keyId,
      'unit_id': unitId,
      'sources': sourcesJson,
      'consumptions': consumptionsJson,
    };
  }
}

class const NewExerciseInput({
  required final String propertyId,
  required final String periodStart,
  required final String periodEnd,
}) {
  Map<String, Object?> toJson() => {
    'property_id': propertyId,
    'period_start': periodStart,
    'period_end': periodEnd,
    'items': <Object?>[],
  };
}

class const PlanInput(final PlanBasis basis, final String reason) {
  Map<String, Object?> toJson() => {
    'basis': basis.key,
    'reason': reason.trim(),
  };
}
