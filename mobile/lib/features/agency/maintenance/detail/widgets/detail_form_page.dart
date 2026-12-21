import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/state_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../models/intervention_detail.dart';
import '../../../viewmodels/agency_access_viewmodels.dart';
import '../../../viewmodels/agency_intervention_viewmodel.dart';

/// Coque des pages de saisie rattachées à une intervention : charge la fiche,
/// refuse l'écriture à un rôle en lecture seule, puis laisse la page remplir.
class const DetailFormPage({
  super.key,
  required final String title,
  required final Widget Function(
    BuildContext context,
    InterventionDetail detail,
    AgencyInterventionViewModel viewModel,
  )
  builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgencyInterventionViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final readOnly = access.state.dataOrNull?.maintenanceWrite == false;
    return SubPageScaffold(
      title: title,
      fallbackRoute: RouteName.agencyInterventions,
      body: readOnly
          ? const StateMessage(
              message:
                  'Votre rôle ne permet pas de modifier les interventions.',
            )
          : AsyncBody<InterventionDetail>(
              state: viewModel.state,
              onRetry: viewModel.load,
              builder: (context, detail) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(AppSpacing.screenGutter),
                child: builder(context, detail, viewModel),
              ),
            ),
    );
  }
}
