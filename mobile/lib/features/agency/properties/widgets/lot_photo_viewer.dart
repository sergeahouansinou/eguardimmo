import 'package:flutter/material.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import 'lot_controls.dart';
import 'lot_icons.dart';

typedef LotViewerPhoto = ({String? path, String label});

/// Action du pied de la visionneuse (photo principale) : libellé, état et
/// envoi dépendent de la photo affichée.
class const LotViewerAction({
  required final String Function(int index) label,
  required final bool Function(int index) disabled,
  required final Future<void> Function(int index) run,
}) {}

Future<void> showLotPhotoViewer(
  BuildContext context, {
  required List<LotViewerPhoto> photos,
  required int index,
  LotViewerAction? action,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) =>
        LotPhotoViewer(photos: photos, initial: index, action: action),
  ),
);

class const LotPhotoViewer({
  super.key,
  required final List<LotViewerPhoto> photos,
  required final int initial,
  final LotViewerAction? action,
}) extends StatefulWidget {
  @override
  State<LotPhotoViewer> createState() => _LotPhotoViewerState();
}

class _LotPhotoViewerState() extends State<LotPhotoViewer> {
  late int _index = widget.initial.clamp(0, widget.photos.length - 1);
  bool _busy = false;

  void _go(int step) {
    final count = widget.photos.length;
    setState(() => _index = (_index + step + count) % count);
  }

  Future<void> _run(LotViewerAction action) async {
    setState(() => _busy = true);
    try {
      await action.run(_index);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.photos.length;
    final photo = widget.photos[_index];
    final action = widget.action;
    return Scaffold(
      backgroundColor: AgColors.inkFill,
      body: SafeArea(
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: 'Photo en plein écran',
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      _ViewerButton(
                        icon: AgIcons.close,
                        label: 'Fermer',
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Text(
                          '${_index + 1} / $count',
                          textAlign: TextAlign.center,
                          style: AgText.of(
                            14,
                            20,
                            weight: FontWeight.w600,
                            color: AgColors.onAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    spacing: 4,
                    children: [
                      _ViewerButton(
                        icon: LotIcons.prev,
                        label: 'Photo précédente',
                        height: 56,
                        veil: true,
                        onTap: () => _go(-1),
                      ),
                      Expanded(
                        child: Center(
                          child: SizedBox(
                            height: 300,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LotPhotoImage(
                                key: ValueKey(_index),
                                path: photo.path,
                                label: photo.label,
                                cacheWidth: 1200,
                              ),
                            ),
                          ),
                        ),
                      ),
                      _ViewerButton(
                        icon: AgIcons.chevron,
                        label: 'Photo suivante',
                        height: 56,
                        veil: true,
                        onTap: () => _go(1),
                      ),
                    ],
                  ),
                ),
              ),
              if (action != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  child: _ViewerFooterButton(
                    label: action.label(_index),
                    enabled: !_busy && !action.disabled(_index),
                    onTap: () => _run(action),
                  ),
                )
              else
                const SizedBox(height: 90),
            ],
          ),
        ),
      ),
    );
  }
}

class const _ViewerButton({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final double height = 40,
  final bool veil = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: veil ? const Color(0x1FFFFFFF) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: height,
          child: Icon(icon, size: 22, color: AgColors.onAccent),
        ),
      ),
    ),
  );
}

class const _ViewerFooterButton({
  required final String label,
  required final bool enabled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1 : .45,
    child: Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AgColors.accentFill,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: 46,
            width: double.infinity,
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgText.of(
                  15,
                  20,
                  weight: FontWeight.w600,
                  color: AgColors.onAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
