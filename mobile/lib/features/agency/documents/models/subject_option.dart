import 'document_kinds.dart';
import 'library_document.dart';

/// Rattachement proposé dans un sélecteur : libellé lisible et détail.
class const SubjectOption({
  required final SubjectType type,
  required final String id,
  required final String label,
  final String? detail,
}) {
  DocumentSubject get subject => DocumentSubject(typeKey: type.key, id: id);

  @override
  bool operator ==(Object other) =>
      other is SubjectOption && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);
}

class const SubjectResults({
  required final List<SubjectOption> options,
  required final bool hasMore,
}) {
  static const empty = SubjectResults(options: [], hasMore: false);
}
