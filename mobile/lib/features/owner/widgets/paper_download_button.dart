import 'package:flutter/material.dart';

import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/space_style.dart';

/// Bouton icône de téléchargement (40 px) ; une ombre de document pendant la
/// préparation du fichier.
class const PaperDownloadButton({
  super.key,
  required final String label,
  required final bool busy,
  required final void Function(Rect? origin)? onDownload,
}) extends StatelessWidget {
  static Rect? _origin(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox ? box.localToGlobal(Offset.zero) & box.size : null;
  }

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const SizedBox.square(
        dimension: 40,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 28,
            child: Skeleton(
              kind: SkeletonKind.document,
              bare: true,
              label: 'Préparation du document',
            ),
          ),
        ),
      );
    }
    final download = onDownload;
    return Builder(
      builder: (context) => Tooltip(
        message: label,
        child: Semantics(
          button: true,
          enabled: download != null,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: download == null ? null : () => download(_origin(context)),
            child: const SizedBox.square(
              dimension: 40,
              child: Center(
                child: Icon(
                  SpIcons.download,
                  size: 20,
                  color: HomeColors.text2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
