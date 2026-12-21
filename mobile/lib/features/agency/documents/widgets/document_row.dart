import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/document_kinds.dart';
import '../models/documents_overview.dart';
import '../models/library_document.dart';

PillTone scanTone(ScanStatus status) => switch (status) {
  ScanStatus.clean => PillTone.success,
  ScanStatus.pending => PillTone.info,
  ScanStatus.unverifiable => PillTone.warning,
  ScanStatus.infected => PillTone.danger,
};

IconData fileIcon(DocumentFile file) => file.isPdf
    ? Icons.picture_as_pdf_outlined
    : file.isImage
    ? Icons.image_outlined
    : Icons.insert_drive_file_outlined;

String subjectText(DocumentSubject? subject, DocumentsOverview? overview) =>
    subject == null
    ? 'Sans rattachement'
    : overview?.labelOf(subject) ?? subject.typeLabel;

/// Une pièce de la bibliothèque, dans le mode d'affichage choisi.
class const DocumentRow({
  super.key,
  required final LibraryDocument document,
  required final DisplayMode mode,
  required final VoidCallback onTap,
  final DocumentsOverview? overview,
  final bool showSubject = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final file = document.file;
    final size = Formatters.fileSize(file.sizeBytes);
    final where = showSubject ? subjectText(document.subject, overview) : null;
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: file.name,
        subtitle: [document.kind.label, ?where].join(' · '),
        trailing: file.scanStatus.readable ? size : file.scanStatus.label,
        trailingColor: file.scanStatus.readable
            ? null
            : scanTone(file.scanStatus).color(context.palette),
        onTap: onTap,
      );
    }
    return RegisterRow(
      icon: fileIcon(file),
      iconTone: scanTone(file.scanStatus),
      title: file.name,
      subtitle: [document.kind.label, ?where].join(' · '),
      status: StatusPill(
        label: document.archived ? 'Archivé' : file.scanStatus.label,
        tone: document.archived ? PillTone.neutral : scanTone(file.scanStatus),
      ),
      note: '${Formatters.dateLong(document.createdAt.toLocal())} · $size',
      onTap: onTap,
    );
  }
}
