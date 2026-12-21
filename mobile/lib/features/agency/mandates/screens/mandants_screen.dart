import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/mandant.dart';
import '../viewmodels/mandants_viewmodels.dart';
import '../widgets/mandate_cards.dart';

class const MandantsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MandantsViewModel>();
    final display = context.read<ListDisplayController<MandantRow>>();
    void open(MandantRow row) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyMandants,
      arguments: ResourceArgs(row.id),
    );
    return SubPageScaffold(
      title: 'Mandants',
      fallbackRoute: RouteName.agencyMandatesHome,
      body: DisplayListView<MandantRow>(
        controller: display,
        state: viewModel.state,
        onRefresh: viewModel.load,
        emptyMessage: 'Aucun mandant pour le moment.',
        itemBuilder: (context, item, mode) => switch (mode) {
          DisplayMode.compact => CompactRow(
            title: item.mandant.displayName,
            subtitle: '${item.state.label} · ${item.mainMandateReference}',
            trailing: '${item.unitCount} lot${item.unitCount > 1 ? 's' : ''}',
            onTap: () => open(item),
          ),
          _ => MandantCard(row: item, onTap: () => open(item)),
        },
      ),
    );
  }
}
