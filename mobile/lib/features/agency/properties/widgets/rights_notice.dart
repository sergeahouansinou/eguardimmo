import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../models/agency_access.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/rights.dart';

class const RightsNotice(final AgencyAccessViewModel access, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = access.state;
    final AgencyAccess? data = state.dataOrNull;
    final Widget? notice = switch ((data, state)) {
      (final AgencyAccess rights, _) when !rights.canEditProperties =>
        const InlineMessage(
          message: 'Lecture seule : votre rôle ne permet pas de modifier les biens et les lots.',
          tone: PillTone.info,
        ),
      (null, Failed<AgencyAccess>(:final message)) => RefreshFailureBanner(
        message: 'Droits indisponibles : $message',
        onRetry: access.load,
        padding: EdgeInsets.zero,
      ),
      _ => null,
    };
    if (notice == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.md,
        AppSpacing.screenGutter,
        0,
      ),
      child: notice,
    );
  }
}
