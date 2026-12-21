import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/inspection_row.dart';
import '../viewmodels/inspections_viewmodel.dart';
import '../widgets/inspection_presentation.dart';

class const InspectionsScreen({super.key, final String? leaseId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionsViewModel>();
    final display = context.read<ListDisplayController<InspectionRow>>();
    Future<void> open(InspectionRow row) async {
      await Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyInspection,
        arguments: ResourceArgs(row.id),
      );
      if (context.mounted) await viewModel.load();
    }

    return SubPageScaffold(
      title: 'États des lieux',
      fallbackRoute: RouteName.agencyHome,
      action: TextButton(
        onPressed: () async {
          await Navigator.pushNamed<Object?>(
            context,
            RouteName.agencyInspectionNew,
            arguments: leaseId == null ? null : ResourceArgs(leaseId!),
          );
          if (context.mounted) await viewModel.load();
        },
        child: const Text('Nouveau'),
      ),
      body: DisplayListView<InspectionRow>(
        controller: display,
        state: viewModel.state,
        onRefresh: viewModel.load,
        emptyMessage:
            'Aucun état des lieux enregistré. Créez-en un depuis « Nouveau ».',
        noMatchMessage: 'Aucun état des lieux ne correspond à ces critères.',
        itemBuilder: (context, row, mode) => switch (mode) {
          DisplayMode.compact => CompactRow(
            title: '${row.kind.label} · ${row.unitLabel}',
            subtitle: row.tenantsLabel,
            trailing: row.publicationLabel,
            onTap: () => open(row),
          ),
          _ => InspectionCard(row: row, onTap: () => open(row)),
        },
      ),
    );
  }
}
