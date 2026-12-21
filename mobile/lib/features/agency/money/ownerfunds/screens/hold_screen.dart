import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/payout_hold.dart';
import '../viewmodels/holds_viewmodel.dart';
import '../widgets/hold_tiles.dart';
import '../widgets/owner_funds_parts.dart';

class const HoldScreen({super.key, required final String name})
    extends StatefulWidget {
  @override
  State<HoldScreen> createState() => _HoldScreenState();
}

class _HoldScreenState()
    extends State<HoldScreen>
    with OwnerFundsWrites<HoldScreen> {
  Future<void> _release(HoldViewModel model, PayoutHold hold) async {
    final confirmed = await confirmAction(
      context,
      title: 'Lever cette retenue ?',
      message:
          '${widget.name} : ${holdAmountText(hold).toLowerCase()}, motif '
          '« ${hold.reason.label} ». Le solde redevient reversible au prochain '
          'lot.',
      confirmLabel: 'Lever la retenue',
      keepLabel: 'Conserver',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await report(
      () => model.release(reauthRunnerOf(context)),
      'Retenue levée.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<HoldViewModel>();
    final access = ownerFundsAccessOf(context);
    final hold = model.state.dataOrNull;
    final canRelease = hold != null && hold.isActive && access.canSensitive;
    return SubPageScaffold(
      title: 'Retenue',
      fallbackRoute: MoneyRoutes.holds,
      footer: canRelease
          ? AppButton(
              label: 'Lever la retenue',
              expanded: true,
              loading: model.busy,
              onPressed: () => _release(model, hold),
            )
          : null,
      body: AsyncBody<PayoutHold>(
        state: model.state,
        onRetry: model.load,
        builder: (context, hold) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            ?writeErrorBanner,
            InfoCard(
              child: Column(
                children: [
                  KeyValueRow(label: 'Mandant', value: widget.name),
                  KeyValueRow(
                    label: 'Statut',
                    value: hold.isActive ? 'Active' : 'Levée',
                    tone: hold.isActive ? PillTone.warning : PillTone.neutral,
                  ),
                  KeyValueRow(label: 'Nature', value: hold.kind.label),
                  KeyValueRow(
                    label: 'Montant retenu',
                    value: holdAmountText(hold),
                    emphasized: true,
                  ),
                  KeyValueRow(label: 'Motif', value: hold.reason.label),
                  if (hold.comment != null)
                    KeyValueRow(label: 'Commentaire', value: hold.comment!),
                  KeyValueRow(
                    label: 'Posée le',
                    value: dayText(hold.createdAt),
                  ),
                  if (hold.releasedAt != null)
                    KeyValueRow(
                      label: 'Levée le',
                      value: dayText(hold.releasedAt),
                    ),
                ],
              ),
            ),
            if (hold.isActive && !access.canSensitive) ...[
              const SizedBox(height: AppSpacing.lg),
              const ReadOnlyNotice(),
            ],
          ],
        ),
      ),
    );
  }
}
