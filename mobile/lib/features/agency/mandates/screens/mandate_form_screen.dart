import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/mandate_options.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import '../viewmodels/mandate_form_viewmodel.dart';
import '../widgets/mandate_form_body.dart';

class const MandateFormScreen({super.key, required final bool editing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MandateFormViewModel>();
    return SubPageScaffold(
      title: editing ? 'Modifier le mandat' : 'Nouveau mandat',
      fallbackRoute: RouteName.agencyMandatesHome,
      body: AsyncBody<MandateFormSetup>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, setup) => MandateFormBody(
          setup: setup,
          viewModel: viewModel,
          parties: context.read<SearchOptionsViewModel<PartyOption>>(),
          units: context.read<SearchOptionsViewModel<UnitOption>>(),
        ),
      ),
    );
  }
}
