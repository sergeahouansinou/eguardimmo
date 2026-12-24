import '../../../../core/services/api_exception.dart';
import '../models/catalog_models.dart';
import '../models/drafts.dart';
import '../services/catalog_service.dart';
import '../services/units_service.dart';
import 'write_guard.dart';

class const LotBulkResult({required final int created, final String? error}) {}

/// Création en série de lots d'un bien : références à la suite des existantes
/// (archivées comprises, car une référence reste réservée), une par appel.
class LotBulkCreator(
  final UnitsService _units,
  final CatalogService _catalog,
  final String organization,
  final String propertyId,
) {
  static const maxCount = 50;
  static const _maxSkips = 20;
  static const _maxLength = 60;
  static final RegExp _suffix = RegExp(r'^(.*?)(\d+)$');

  static (String, int) nextReference(Iterable<String> references) {
    final counts = <String, int>{};
    final highest = <String, int>{};
    for (final reference in references) {
      final match = _suffix.firstMatch(reference.trim());
      if (match == null) continue;
      final prefix = match.group(1)!;
      final number = int.tryParse(match.group(2)!);
      if (number == null) continue;
      counts[prefix] = (counts[prefix] ?? 0) + 1;
      if (number > (highest[prefix] ?? 0)) highest[prefix] = number;
    }
    if (counts.isEmpty) return ('A', 1);
    var best = counts.keys.first;
    for (final prefix in counts.keys) {
      if (counts[prefix]! > counts[best]!) best = prefix;
    }
    return (best, highest[best]! + 1);
  }

  Future<LotBulkResult> create(int count, Iterable<String> references) async {
    if (count < 1 || count > maxCount) return const LotBulkResult(created: 0);
    final type = _pickType(await _catalog.terms(organization, 'unit_type'));
    if (type == null) {
      return const LotBulkResult(
        created: 0,
        error: 'Aucun type de lot n’est disponible : créez le lot depuis le formulaire.',
      );
    }
    final (prefix, first) = nextReference(references);
    var next = first;
    var created = 0;
    while (created < count) {
      var skips = 0;
      var done = false;
      while (!done) {
        final reference = '$prefix$next';
        if (reference.length > _maxLength) {
          return LotBulkResult(
            created: created,
            error:
                'La référence « $reference » dépasse $_maxLength caractères.',
          );
        }
        try {
          await _units.create(
            organization,
            UnitDraft(
              propertyId: propertyId,
              unitTypeTermId: type.id,
              reference: reference,
              characteristics: const {},
              customFields: const {},
              tagIds: const [],
            ),
          );
          created++;
          done = true;
        } on ApiException catch (error) {
          if (error.code == 'unit_reference_taken' && skips < _maxSkips) {
            skips++;
          } else {
            return LotBulkResult(
              created: created,
              error: PropertiesErrors.of(error),
            );
          }
        }
        next++;
      }
    }
    return LotBulkResult(created: created);
  }

  static CatalogTerm? _pickType(List<CatalogTerm> terms) {
    final residential = [
      for (final term in terms)
        if (term.semanticKey == 'residential') term,
    ];
    for (final term in residential) {
      if (term.key == 'apartment') return term;
    }
    if (residential.isNotEmpty) return residential.first;
    return terms.isEmpty ? null : terms.first;
  }
}
