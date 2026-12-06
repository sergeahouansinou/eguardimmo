import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/tenant_intervention.dart';
import '../viewmodels/requests_viewmodel.dart';
import '../widgets/request_card.dart';

class const RequestsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RequestsViewModel>();
    Future<void> open(String route, [Object? arguments]) async {
      await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
      if (context.mounted) await viewModel.load();
    }

    return SubPageScaffold(
      title: 'Demandes d’intervention',
      fallbackRoute: RouteName.tenantHome,
      action: Semantics(
        container: true,
        label: 'Signaler un problème',
        button: true,
        excludeSemantics: true,
        child: TextButton(
          onPressed: () => open(RouteName.tenantNewRequest),
          child: const Text('Signaler'),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<List<TenantIntervention>>(
          skeleton: SkeletonKind.list,
          state: viewModel.state,
          onRetry: viewModel.load,
          isEmpty: (items) => items.isEmpty,
          emptyMessage: 'Vous n’avez signalé aucun problème. Touchez « Signaler » en haut à droite.',
          builder: (context, items) => ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            itemCount: items.length,
            itemBuilder: (context, index) => RuledItem(
              position: RuledPosition.of(index, items.length),
              child: RequestCard(
                request: items[index],
                onTap: () => open(
                  RouteName.tenantRequest,
                  ResourceArgs(items[index].id),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
