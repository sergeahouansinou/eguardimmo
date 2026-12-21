import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/tenant_party.dart';
import '../viewmodels/tenants_viewmodels.dart';
import '../widgets/tenant_form.dart';

/// Création (sans fiche) ou modification (fiche chargée) d'un locataire.
class const TenantFormScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantFormViewModel>();
    return switch (viewModel.state) {
      Loaded<TenantProfile?>(:final data) => TenantForm(
        key: ValueKey(data?.lockVersion),
        viewModel: viewModel,
        profile: data,
        fallbackRoute: RouteName.agencyTenantsHome,
      ),
      Failed<TenantProfile?>(:final message) => SubPageScaffold(
        title: 'Locataire',
        fallbackRoute: RouteName.agencyTenantsHome,
        body: StateMessage(
          message: message,
          actionLabel: 'Réessayer',
          onAction: viewModel.load,
        ),
      ),
      _ => const SubPageScaffold(
        title: 'Locataire',
        fallbackRoute: RouteName.agencyTenantsHome,
        body: Skeleton(kind: SkeletonKind.detail),
      ),
    };
  }
}
