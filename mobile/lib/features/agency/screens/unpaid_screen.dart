import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/display/display_list_view.dart';
import '../../../core/display/list_display_controller.dart';
import '../../../core/display/list_display_options.dart';
import '../../../core/models/money.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/compact_row.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/unpaid_item.dart';
import '../viewmodels/agency_viewmodels.dart';
import '../widgets/agency_cards.dart';

class const UnpaidScreen({super.key}) extends StatelessWidget {
  static String days(int count) => '$count jour${count > 1 ? 's' : ''}';

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UnpaidViewModel>();
    final display = context.read<ListDisplayController<UnpaidItem>>();
    final items = viewModel.state.dataOrNull ?? const <UnpaidItem>[];
    void open(UnpaidItem item) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnpaidItem,
      arguments: ItemArgs(item),
    );
    return SubPageScaffold(
      title: 'Impayés',
      fallbackRoute: RouteName.agencyHome,
      action: AppIconButton(
        icon: Icons.gavel_rounded,
        tooltip: 'Recouvrement',
        onPressed: () =>
            Navigator.pushNamed<Object?>(context, RouteName.agencyRecoveryHome),
      ),
      body: DisplayListView<UnpaidItem>(
        controller: display,
        state: viewModel.state,
        onRefresh: viewModel.load,
        emptyMessage: 'Aucun impayé : toutes les échéances sont à jour.',
        header: [if (items.isNotEmpty) _Total(items: items)],
        itemBuilder: (context, item, mode) => switch (mode) {
          DisplayMode.compact => CompactRow(
            title: item.partyName ?? 'Locataire non renseigné',
            subtitle:
                '${days(item.daysOverdue)} de retard · ${item.leaseReference}',
            trailing: item.outstanding.text,
            trailingColor: context.palette.onDangerSoft,
            onTap: () => open(item),
          ),
          _ => UnpaidCard(item: item, onTap: () => open(item)),
        },
      ),
    );
  }
}

class const _Total({required final List<UnpaidItem> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final totals = <String, int>{};
    for (final item in items) {
      totals.update(
        item.outstanding.currency,
        (sum) => sum + item.outstanding.minor,
        ifAbsent: () => item.outstanding.minor,
      );
    }
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(label: 'Créances en retard', value: '${items.length}'),
          KeyValueRow(
            label: 'Reste dû',
            value: [
              for (final MapEntry(:key, :value) in totals.entries)
                Money(value, key).text,
            ].join(' + '),
            emphasized: true,
          ),
        ],
      ),
    );
  }
}
