import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../models/role_matrix.dart';
import '../viewmodels/team_viewmodel.dart';

/// Rend [builder] avec la matrice des droits ; chargement et échec (avec
/// reprise) sont explicites, la matrice n'est jamais présumée.
class const RightsGate({
  super.key,
  required final Widget Function(BuildContext context, RoleMatrix matrix)
  builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rights = context.watch<TeamRightsViewModel>();
    return AsyncBody<RoleMatrix>(
      skeleton: SkeletonKind.compact,
      state: rights.state,
      onRetry: rights.load,
      builder: builder,
    );
  }
}

extension RightsAccess on BuildContext {
  bool get canManageTeam =>
      watch<TeamRightsViewModel>().state.dataOrNull?.canManageTeam ?? false;
}
