import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../services/team_service.dart';
import '../viewmodels/team_viewmodel.dart';

class const TeamScope({
  super.key,
  required final String organization,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MultiProvider(
    key: ValueKey(organization),
    providers: [
      ChangeNotifierProvider(
        create: (c) =>
            TeamViewModel(c.read<TeamService>(), organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (c) =>
            TeamRightsViewModel(c.read<TeamService>(), organization)..load(),
      ),
    ],
    child: child,
  );
}
