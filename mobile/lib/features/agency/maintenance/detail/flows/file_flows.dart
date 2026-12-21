import 'package:flutter/material.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../models/intervention_parts.dart';
import '../../../widgets/intervention_flows.dart';
import '../models/detail_commands.dart';
import '../viewmodels/intervention_work_actions.dart';
import '../widgets/attachment_picker.dart';

class const FileFlows(
  final InterventionWorkActions work,
  final ReportWrite report,
) {
  static const maxFiles = 30;

  /// Photo avant/après : appareil photo ou galerie. Rapport : PDF ou image.
  Future<void> add(
    BuildContext context, {
    required UploadKind kind,
    required String title,
  }) async {
    final source = await chooseAttachmentSource(
      context,
      title: title,
      documents: kind == UploadKind.report,
    );
    if (source == null || !context.mounted) return;
    final picked = await pickAttachment(context, source);
    if (picked == null || !context.mounted) return;
    final file = picked.file;
    if (file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(picked.error ?? 'Fichier refusé.')),
      );
      return;
    }
    await report(() async {
      final result = await work.upload(
        bytes: file.bytes,
        fileName: file.name,
        mimeType: file.mimeType,
        kind: kind,
      );
      return switch (result) {
        (file: null, error: final message?) => WriteRefused(message),
        (file: null, error: null) => const WriteIgnored(),
        _ => const WriteDone(),
      };
    }, 'Pièce ajoutée.');
  }

  Future<void> share(
    BuildContext context,
    InterventionFile file, {
    required bool toOwner,
  }) async {
    await report(
      () => work.shareFile(file.id, toOwner: toOwner),
      toOwner ? 'Pièce partagée avec le propriétaire.' : 'Partage retiré.',
    );
  }
}
