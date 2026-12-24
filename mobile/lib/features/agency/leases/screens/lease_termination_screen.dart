import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/widgets/async_body.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../models/lease_end_context.dart';
import '../models/lease_end_dates.dart';
import '../viewmodels/lease_termination_viewmodel.dart';
import '../widgets/end/end_lease_summary.dart';
import '../widgets/end/termination_sheet.dart';

/// Fin de bail : le rappel du bail en fond, la feuille de résiliation ouverte
/// d'office et réouvrable depuis le pied.
class const LeaseTerminationScreen({super.key, final int initialMode = 0})
    extends StatefulWidget {
  @override
  State<LeaseTerminationScreen> createState() => _LeaseTerminationScreenState();
}

class _LeaseTerminationScreenState() extends State<LeaseTerminationScreen> {
  bool _opened = false;

  Future<void> _open(LeaseTerminationViewModel viewModel) async {
    final today = LeaseEndDates.day(context.read<AppClock>().now());
    final message = await showKitSheet<String>(
      context,
      builder: (_) => TerminationSheet(
        viewModel: viewModel,
        today: today,
        initialMode: widget.initialMode,
      ),
    );
    if (message != null && mounted) showKitToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseTerminationViewModel>();
    final data = viewModel.state.dataOrNull;
    if (!_opened && data != null && data.lease.canOperate) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(viewModel);
      });
    }
    return KitScreen(
      title: 'Contrat',
      dock: data != null && data.lease.canOperate
          ? KitDock(
              left: KitDockAction(
                label: 'Rouvrir la fin de bail',
                onPressed: () => _open(viewModel),
              ),
            )
          : null,
      body: AsyncBody<LeaseEndContext>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, end) => KitList(
          onRefresh: viewModel.load,
          children: [
            EndLeaseSummary(lease: end.lease),
            if (!end.lease.canOperate)
              const KitNote(
                text:
                    'Ce bail n’est plus en cours : la fin de bail ne peut plus '
                    'être modifiée.',
              ),
            EndFacts(
              rows: [
                ('Loyer mensuel', end.monthlyTotal?.text ?? '—', null),
                ('Période', leasePeriodText(end.lease), null),
                (
                  'Solde du locataire',
                  end.balance?.balance.text ?? 'Non vérifiable',
                  (end.balance?.balance.minor ?? 0) > 0
                      ? KitColors.error
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
