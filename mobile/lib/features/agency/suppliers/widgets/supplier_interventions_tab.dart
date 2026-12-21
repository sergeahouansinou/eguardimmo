import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/async_list_view.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../models/agency_intervention.dart';
import '../../widgets/agency_cards.dart';
import '../services/suppliers_service.dart';
import '../viewmodels/supplier_activity_viewmodels.dart';

void openIntervention(BuildContext context, String id) =>
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyIntervention,
      arguments: ResourceArgs(id),
    );

class const SupplierInterventionsTab({
  super.key,
  required final String organization,
  required final String partyId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => SupplierInterventionsViewModel(
      c.read<SuppliersService>(),
      organization,
      partyId,
    )..load(),
    child: const _InterventionsList(),
  );
}

class const _InterventionsList() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupplierInterventionsViewModel>();
    return AsyncListView<AgencyIntervention>(
      state: viewModel.state,
      onRefresh: viewModel.load,
      emptyMessage: 'Aucune intervention confiée à ce prestataire.',
      itemBuilder: (context, intervention) => RegisterRow(
        title: intervention.title,
        subtitle: '${intervention.reference} · ${intervention.unitLabel}',
        status: StatusPill(
          label: intervention.status.label,
          tone: interventionTone(intervention.status),
        ),
        note: intervention.estimatedAmount?.text,
        onTap: () => openIntervention(context, intervention.id),
      ),
    );
  }
}
