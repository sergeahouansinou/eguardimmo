import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_frame.dart';
import '../models/tenant_form_data.dart';
import '../viewmodels/tenant_form_viewmodel.dart';
import '../widgets/form/tenant_form_body.dart';

/// Création (sans fiche) ou modification (fiche chargée) d'un locataire.
class const TenantFormScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantFormViewModel>();
    final editing = viewModel.partyId != null;
    if (viewModel.state.dataOrNull case final data?) {
      return TenantFormBody(key: ValueKey(viewModel.partyId), data: data);
    }
    return KitScreen(
      title: editing ? 'Modifier le locataire' : 'Nouveau locataire',
      body: AsyncBody<TenantFormData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}
