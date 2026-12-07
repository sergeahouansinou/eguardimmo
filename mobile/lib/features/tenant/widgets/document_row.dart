import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/skeleton.dart';

/// Ligne d'un document téléchargeable : titre, détail discret et bouton
/// texte court (« PDF », « Image ») ; une ombre de document pendant la
/// préparation.
class const DocumentRow({
  super.key,
  required final String title,
  required final String detail,
  required final String downloadLabel,
  required final bool busy,
  required final bool available,
  required final void Function(Rect? origin)? onDownload,
  final String buttonLabel = 'PDF',
  final String? amount,
}) extends StatelessWidget {
  static Rect? _origin(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox ? box.localToGlobal(Offset.zero) & box.size : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final download = onDownload;
    return InfoCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xxs,
              children: [
                Text(title, style: theme.textTheme.labelLarge),
                Text(
                  [?amount, detail].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: context.palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (busy)
            const SizedBox(
              width: 22,
              height: 28,
              child: Skeleton(
                kind: SkeletonKind.document,
                bare: true,
                label: 'Préparation du document',
              ),
            )
          else if (available)
            Builder(
              builder: (context) => Semantics(
                container: true,
                label: downloadLabel,
                button: true,
                excludeSemantics: true,
                child: TextButton(
                  onPressed: download == null
                      ? null
                      : () => download(_origin(context)),
                  child: Text(buttonLabel),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
