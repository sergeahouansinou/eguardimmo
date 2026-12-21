import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/documents_access.dart';
import '../models/documents_overview.dart';

/// Bandeaux d'état de l'écran : droits indisponibles ou lecture seule, noms
/// de rattachement indisponibles. Rien n'est tu : chaque manque se dit.
class const DocumentsNotices({
  super.key,
  required final LoadState<DocumentsAccess> access,
  required final VoidCallback onRetryAccess,
  required final LoadState<DocumentsOverview> overview,
  required final VoidCallback onRetryOverview,
}) extends StatelessWidget {
  static const readOnly =
      'Lecture seule : votre rôle ne permet pas de déposer ni d’archiver des documents.';

  @override
  Widget build(BuildContext context) {
    final notices = <Widget>[
      if (access.dataOrNull case DocumentsAccess(write: false))
        const InlineMessage(message: readOnly, tone: PillTone.info)
      else if (access case Failed<DocumentsAccess>(:final message))
        RefreshFailureBanner(
          message: 'Droits indisponibles : $message',
          onRetry: onRetryAccess,
          padding: EdgeInsets.zero,
        ),
      if (overview case Failed<DocumentsOverview>(:final message))
        RefreshFailureBanner(
          message: 'Noms des rattachements indisponibles : $message',
          onRetry: onRetryOverview,
          padding: EdgeInsets.zero,
        ),
    ];
    if (notices.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.md,
        AppSpacing.screenGutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: notices,
      ),
    );
  }
}
