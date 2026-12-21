import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'detail_style.dart';

/// Bouton rond translucide de la visionneuse.
class const ViewerButton({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0x80000000),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// Une page de la visionneuse : pincement et déplacement ; [zoomed] pilote le
/// bouton de zoom et remonte l'état quand l'utilisateur pince lui-même.
class const ZoomablePhoto({
  super.key,
  required final bool zoomed,
  required final ValueChanged<bool> onZoomChanged,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState() extends State<ZoomablePhoto> {
  static const _zoomScale = 2.2;
  final _controller = TransformationController();

  @override
  void didUpdateWidget(ZoomablePhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.zoomed == oldWidget.zoomed) return;
    final scale = _controller.value.getMaxScaleOnAxis();
    if (widget.zoomed && scale <= 1.01) {
      _controller.value = Matrix4.diagonal3Values(_zoomScale, _zoomScale, 1);
    } else if (!widget.zoomed && scale > 1.01) {
      _controller.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _controller,
      maxScale: 5,
      onInteractionEnd: (_) =>
          widget.onZoomChanged(_controller.value.getMaxScaleOnAxis() > 1.01),
      child: widget.child,
    );
  }
}

/// Pastilles de position : la photo courante est un anneau.
class const ViewerDots({
  super.key,
  required final int count,
  required final int current,
  required final ValueChanged<int> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Semantics(
            button: true,
            selected: i == current,
            label: 'Photo ${i + 1}',
            excludeSemantics: true,
            child: InkResponse(
              onTap: () => onPick(i),
              child: SizedBox(
                width: 24,
                height: 44,
                child: Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == current
                          ? Colors.transparent
                          : const Color(0x66FFFFFF),
                      border: i == current
                          ? Border.all(color: Colors.white, width: 1.5)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// J'aime, fiche et partage, sous un filet clair.
class const ViewerActions({
  super.key,
  required final bool favorite,
  required final VoidCallback onFavorite,
  required final VoidCallback onDetails,
  required final VoidCallback onShare,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0x2EFFFFFF))),
      ),
      child: Row(
        children: [
          _Action(
            icon: favorite ? HomeIcons.heartFilled : HomeIcons.heart,
            label: 'J’aime',
            selected: favorite,
            onTap: onFavorite,
          ),
          _Action(
            icon: ReviewIcons.details,
            label: 'Voir les détails',
            onTap: onDetails,
          ),
          _Action(icon: ReviewIcons.share, label: 'Partager', onTap: onShare),
        ],
      ),
    );
  }
}

class const _Action({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final bool selected = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Icon(icon, size: 20, color: Colors.white),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
