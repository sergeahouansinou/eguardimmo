import '../../../../core/utils/json_reader.dart';
import 'library_document.dart';

/// Registre de documents du module Reporting, en lecture seule : il apporte
/// les libellés des rattachements et le nombre de documents actifs et archivés.
class const DocumentsOverview({
  required final Map<String, String> labels,
  required final int active,
  required final int archived,
}) {
  static const empty = DocumentsOverview(labels: {}, active: 0, archived: 0);

  factory DocumentsOverview.fromJson(Map<String, Object?> json) {
    final counts = Json.child(json, 'counts');
    final subjects = Json.list(
      Json.child(json, 'facets')['subjects'],
      'facets.subjects',
    );
    return DocumentsOverview(
      active: Json.integer(counts, 'active'),
      archived: Json.integer(counts, 'archived'),
      labels: {
        for (final entry in subjects)
          DocumentSubject(
            typeKey: Json.string(Json.object(entry, 'rattachement'), 'type'),
            id: Json.string(Json.object(entry, 'rattachement'), 'id'),
          ).key: Json.string(
            Json.object(entry, 'rattachement'),
            'label',
          ),
      },
    );
  }

  String? labelOf(DocumentSubject? subject) =>
      subject == null ? null : labels[subject.key];
}
