import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/app_logger.dart';
import '../../../core/services/attachment_picker.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/inline_message.dart';
import '../models/attachment_rules.dart';

/// Pièces jointes d'un message en préparation : choix sur l'appareil, liste
/// des fichiers retenus avec retrait. Le total (5 fichiers de 10 Mo) est
/// contrôlé avant d'accepter un choix ; le serveur relit le contenu.
class const AttachmentTray({
  super.key,
  required final List<PickedAttachment> files,
  required final ValueChanged<List<PickedAttachment>> onChanged,
  final bool enabled = true,
}) extends StatefulWidget {
  @override
  State<AttachmentTray> createState() => _AttachmentTrayState();
}

class _AttachmentTrayState() extends State<AttachmentTray> {
  static const _maxListHeight = 132.0;

  String? _error;

  Future<void> _add() async {
    final List<PickedAttachment> picked;
    try {
      picked = await context.read<AttachmentPicker>().pick();
    } on Exception catch (error, stack) {
      const AppLogger().error(
        'Choix de fichier impossible',
        error: error,
        stack: stack,
      );
      if (mounted) setState(() => _error = AsyncViewModel.genericFailure);
      return;
    }
    if (picked.isEmpty || !mounted) return;
    final merged = [...widget.files, ...picked];
    final problem = AttachmentRules.problem(merged);
    setState(() => _error = problem);
    if (problem == null) widget.onChanged(merged);
  }

  void _remove(PickedAttachment file) {
    setState(() => _error = null);
    widget.onChanged([
      for (final item in widget.files)
        if (item != file) item,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final files = widget.files;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (files.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: _maxListHeight),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final file in files)
                  _FileRow(
                    file: file,
                    onRemove: widget.enabled ? () => _remove(file) : null,
                  ),
              ],
            ),
          ),
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.xs),
          InlineMessage(message: message),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: files.isEmpty ? 'Joindre un fichier' : 'Ajouter un fichier',
            style: AppButtonStyle.ghost,
            onPressed: widget.enabled ? _add : null,
          ),
        ),
      ],
    );
  }
}

class const _FileRow({
  required final PickedAttachment file,
  required final VoidCallback? onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final size = Formatters.fileSize(file.bytes.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.field,
          border: Border.all(color: p.borderStrong),
        ),
        child: Row(
          children: [
            const SizedBox(width: AppSpacing.md),
            Icon(
              file.mimeType.startsWith('image/')
                  ? Icons.image_outlined
                  : Icons.insert_drive_file_outlined,
              size: AppSpacing.icon,
              color: p.textMuted,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '${file.name} ($size)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            AppIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Retirer ${file.name}',
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
