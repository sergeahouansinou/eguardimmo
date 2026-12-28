import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/models/money.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/services/app_logger.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/utils/api_error_text.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../models/commands.dart';
import '../models/rows.dart';
import '../ownerfunds_route_names.dart';
import '../viewmodels/holds_viewmodel.dart';
import '../widgets/hold_sheet.dart';
import '../widgets/hold_tiles.dart';
import '../widgets/owner_funds_parts.dart';
import '../widgets/payout_filter_chips.dart';

class const HoldsScreen({super.key}) extends StatefulWidget {
  @override
  State<HoldsScreen> createState() => _HoldsScreenState();
}

class _HoldsScreenState()
    extends State<HoldsScreen>
    with OwnerFundsWrites<HoldsScreen> {
  Future<void> _place() async {
    final model = context.read<HoldsViewModel>();
    final HoldChoices choices;
    try {
      choices = await model.mandantChoices();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(
        () => writeError = 'Mandants indisponibles : ${ApiErrorText.of(error)}',
      );
      return;
    } on Exception catch (error, stack) {
      const AppLogger().error(
        'Mandants indisponibles',
        error: error,
        stack: stack,
      );
      if (!mounted) return;
      setState(
        () => writeError =
            'Mandants indisponibles : ${AsyncViewModel.genericFailure}',
      );
      return;
    }
    if (!mounted) return;
    final command = await showAppSheet<HoldCommand>(
      context,
      builder: (_) =>
          HoldSheet(currency: choices.currency, choices: choices.mandants),
    );
    if (command == null || !mounted) return;
    final name = choices.mandants
        .firstWhere((mandant) => mandant.id == command.mandantId)
        .name;
    final confirmed = await confirmAction(
      context,
      title: 'Poser cette retenue ?',
      message:
          '$name : ${command.kind.label.toLowerCase()}'
          '${command.amountMinor == null ? '' : ' de ${Money(command.amountMinor!, choices.currency).text}'}'
          ', motif « ${command.reason.label} ». Les reversements de ce mandant '
          'sont bloqués ou réduits tant que la retenue n’est pas levée.',
      confirmLabel: 'Poser la retenue',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await report(() => model.place(command), 'Retenue posée.');
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<HoldsViewModel>();
    final access = ownerFundsAccessOf(context);
    return SubPageScaffold(
      title: 'Retenues',
      fallbackRoute: RouteName.agencyMoneyHome,
      footer: access.canPrepare
          ? AppButton(
              label: 'Poser une retenue',
              expanded: true,
              loading: model.busy,
              onPressed: _place,
            )
          : null,
      body: DisplayListView<HoldRow>(
        controller: context.read<ListDisplayController<HoldRow>>(),
        state: model.state.map(
          (d) => [for (final h in d.holds) HoldRow(h, d.names.of(h.mandantId))],
        ),
        onRefresh: model.load,
        emptyMessage: model.activeOnly
            ? 'Aucune retenue active.'
            : 'Aucune retenue enregistrée.',
        header: [
          ?writeErrorBanner,
          NamesNotice(notice: model.state.dataOrNull?.names.notice),
          ActiveOnlyChips(
            activeOnly: model.activeOnly,
            onChanged: model.showActiveOnly,
          ),
        ],
        itemBuilder: (context, row, mode) => HoldTile(
          row: row,
          mode: mode,
          onOpen: () async {
            await Navigator.pushNamed<Object?>(
              context,
              OwnerFundsRoutes.hold,
              arguments: NamedArgs(row.hold, row.name),
            );
            if (context.mounted) await model.load();
          },
        ),
      ),
    );
  }
}
