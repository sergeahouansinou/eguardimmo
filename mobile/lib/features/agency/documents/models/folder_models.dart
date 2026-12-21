import 'library_document.dart';

class const FolderArgs({
  required final DocumentSubject subject,
  final String? label,
}) {
  @override
  bool operator ==(Object other) =>
      other is FolderArgs && other.subject == subject && other.label == label;

  @override
  int get hashCode => Object.hash(subject, label);
}

/// Dossier : les pièces actives de la bibliothèque qui partagent un rattachement.
class const FolderGroup({
  required final DocumentSubject subject,
  required final String? label,
  required final int count,
  required final DateTime lastFiledAt,
}) {
  String get title => label ?? '${subject.typeLabel} · nom indisponible';

  @override
  bool operator ==(Object other) =>
      other is FolderGroup &&
      other.subject == subject &&
      other.count == count &&
      other.lastFiledAt == lastFiledAt;

  @override
  int get hashCode => Object.hash(subject, count, lastFiledAt);
}

class const FoldersData({
  required final List<FolderGroup> groups,
  required final int unattached,
  required final int total,
  required final bool truncated,
  required final bool labelsAvailable,
}) {}
