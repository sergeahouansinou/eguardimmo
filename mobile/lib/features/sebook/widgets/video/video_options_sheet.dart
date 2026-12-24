import 'package:flutter/material.dart';

import '../../models/listing_video.dart';
import 'video_sheet.dart';
import 'video_style.dart';

typedef VideoOption = ({VideoReportReason? report, bool delete});

/// Menu « plus » : signaler (avec motif) et, sur ses propres vidéos,
/// supprimer après confirmation. La feuille ne fait rien d'autre que rendre
/// le choix ; l'appelant envoie la demande et confirme par un message bref.
Future<VideoOption?> showVideoOptionsSheet(
  BuildContext context, {
  required bool mine,
}) => showVideoSheet<VideoOption>(
  context,
  builder: (_) => VideoOptionsSheet(mine: mine),
);

enum _View() {
  menu,
  report,
  confirm,
}

class const VideoOptionsSheet({super.key, required final bool mine})
    extends StatefulWidget {
  @override
  State<VideoOptionsSheet> createState() => _VideoOptionsSheetState();
}

class _VideoOptionsSheetState() extends State<VideoOptionsSheet> {
  _View _view = _View.menu;

  void _close() => Navigator.of(context).pop();

  void _go(_View view) => setState(() => _view = view);

  void _report(VideoReportReason reason) =>
      Navigator.of(context).pop<VideoOption>((report: reason, delete: false));

  void _delete() =>
      Navigator.of(context).pop<VideoOption>((report: null, delete: true));

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Options de la vidéo',
      scopesRoute: true,
      explicitChildNodes: true,
      child: AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: switch (_view) {
            _View.menu => [
              _OptionRow(
                icon: VideoIcons.report,
                label: 'Signaler',
                onTap: () => _go(_View.report),
              ),
              if (widget.mine)
                _OptionRow(
                  icon: VideoIcons.delete,
                  label: 'Supprimer',
                  color: VideoColors.destructive,
                  iconColor: VideoColors.destructive,
                  onTap: () => _go(_View.confirm),
                ),
              _OptionRow(
                icon: VideoIcons.close,
                label: 'Fermer',
                color: VideoColors.white60,
                onTap: _close,
              ),
            ],
            _View.report => [
              const _Heading('Signaler la vidéo'),
              for (final reason in VideoReportReason.values)
                _OptionRow(label: reason.label, onTap: () => _report(reason)),
            ],
            _View.confirm => [
              const _Heading('Supprimer la vidéo ?'),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  'Cette action est irréversible.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    color: VideoColors.white62,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: _SheetButton(label: 'Annuler', onTap: _close),
                    ),
                    Expanded(
                      child: _SheetButton(
                        label: 'Supprimer',
                        background: VideoColors.destructive,
                        onTap: _delete,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          },
        ),
      ),
    );
  }
}

class const _Heading(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 17,
            height: 24 / 17,
            fontWeight: FontWeight.w600,
            color: VideoColors.white,
          ),
        ),
      ),
    );
  }
}

class const _OptionRow({
  required final String label,
  required final VoidCallback onTap,
  final IconData? icon,
  final Color color = VideoColors.white,
  final Color iconColor = VideoColors.white70,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 12,
            children: [
              if (icon != null) Icon(icon, size: 20, color: iconColor),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 15, height: 20 / 15, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _SheetButton({
  required final String label,
  required final VoidCallback onTap,
  final Color? background,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: background ?? Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w600,
                  color: VideoColors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
