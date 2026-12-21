import 'dart:typed_data';

import 'document_file_rules.dart';
import 'document_kinds.dart';
import 'library_document.dart';
import 'subject_option.dart';

class const DocumentUploadArgs({final SubjectOption? subject}) {
  @override
  bool operator ==(Object other) =>
      other is DocumentUploadArgs && other.subject == subject;

  @override
  int get hashCode => subject.hashCode;
}

class const PickedDocument({
  required final Uint8List bytes,
  required final String name,
}) {}

class const DepositCommand({
  required final Uint8List bytes,
  required final String fileName,
  required final DocumentFormat format,
  required final LibraryKind kind,
  final DocumentSubject? subject,
  final String? displayName,
  final String? description,
  final DateTime? retentionUntil,
}) {}
