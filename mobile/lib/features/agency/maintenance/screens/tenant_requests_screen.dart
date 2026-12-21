import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../viewmodels/interventions_list_viewmodel.dart';
import '../widgets/interventions_list.dart';

class const TenantRequestsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<AgencyInterventionsViewModel>();
    return SubPageScaffold(
      title: 'Demandes des locataires',
      fallbackRoute: RouteName.agencyMaintenanceHome,
      body: InterventionsList(
        model: model,
        emptyMessage:
            'Aucune demande de locataire en attente de qualification.',
      ),
    );
  }
}
