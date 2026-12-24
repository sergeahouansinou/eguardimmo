import '../../../../../core/services/api_exception.dart';
import 'import_results.dart';
import 'import_row.dart';

/// Lit les lignes refusées par le serveur (`party_import_invalid`,
/// `party_possible_duplicate`) et les rattache aux lignes du fichier.
abstract final class ImportProblemReader() {
  static const invalidCode = 'party_import_invalid';
  static const duplicateCode = 'party_possible_duplicate';
  static const _reasons = {
    'email': 'même e-mail',
    'phone': 'même téléphone',
    'identifier': 'même pièce d’identité',
    'name': 'même nom et même prénom',
  };

  static ImportFailure? read(ApiException error, List<ImportRow> sent) {
    final kind = switch (error.code) {
      invalidCode => ImportFailureKind.invalid,
      duplicateCode => ImportFailureKind.duplicate,
      _ => null,
    };
    final raw = error.extensions['rows'];
    if (kind == null || raw is! List<Object?>) return null;
    final problems = <ImportProblem>[];
    for (final entry in raw) {
      if (entry is! Map<String, Object?>) continue;
      final index = entry['row'];
      if (index is! int || index < 1 || index > sent.length) continue;
      final row = sent[index - 1];
      problems.add(
        kind == ImportFailureKind.invalid
            ? _invalid(row, entry['errors'])
            : _duplicate(row, entry, sent),
      );
    }
    final total = error.extensions['rows_in_error'];
    return ImportFailure(
      kind: kind,
      total: total is int && total >= problems.length ? total : problems.length,
      problems: problems,
    );
  }

  static ImportProblem _invalid(ImportRow row, Object? errors) {
    final messages = <String>[];
    if (errors is Map<String, Object?>) {
      for (final MapEntry(:key, :value) in errors.entries) {
        if (value is! List<Object?>) continue;
        for (final message in value.whereType<String>()) {
          final label = _label(key, row);
          messages.add(label == null ? message : '$label : $message');
        }
      }
    }
    return ImportProblem(
      line: row.line,
      title: messages.isEmpty
          ? 'Cette ligne est refusée par le serveur'
          : messages.first,
      hint: messages.length > 1
          ? messages.skip(1).join(' · ')
          : row.displayName,
    );
  }

  static String? _label(String field, ImportRow row) {
    if (field == 'row') return null;
    if (field.startsWith('address')) return 'Adresse';
    if (field.startsWith('contact_points')) {
      final position = int.tryParse(field.split('.').elementAtOrNull(1) ?? '');
      final types = [
        if (row.email.isNotEmpty) 'E-mail',
        if (row.phone.isNotEmpty) 'Téléphone',
      ];
      return position != null && position < types.length
          ? types[position]
          : 'Coordonnées';
    }
    return switch (field) {
      'last_name' => 'Nom',
      'first_name' => 'Prénom',
      _ => field,
    };
  }

  static ImportProblem _duplicate(
    ImportRow row,
    Map<String, Object?> entry,
    List<ImportRow> sent,
  ) {
    final notes = <String>[];
    final candidates = entry['candidates'];
    if (candidates is List<Object?>) {
      for (final candidate in candidates.whereType<Map<String, Object?>>()) {
        final reasons = [
          for (final reason in (candidate['reasons'] as List<Object?>? ?? []))
            ?_reasons[reason],
        ];
        notes.add(
          'Doublon possible de « ${candidate['display_name']} »'
          '${reasons.isEmpty ? '' : ' (${reasons.join(', ')})'}',
        );
      }
    }
    final rows = entry['duplicate_of_rows'];
    if (rows is List<Object?>) {
      for (final other in rows.whereType<int>()) {
        if (other >= 1 && other <= sent.length) {
          notes.add(
            'Doublon possible de la ligne ${sent[other - 1].line} du fichier',
          );
        }
      }
    }
    return ImportProblem(
      line: row.line,
      title: row.displayName,
      hint: notes.isEmpty ? 'Doublon possible' : notes.join(' · '),
    );
  }
}
