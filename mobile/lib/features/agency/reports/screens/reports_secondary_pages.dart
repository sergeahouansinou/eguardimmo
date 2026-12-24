import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../widgets/register_panel.dart';
import '../widgets/reports_board_panel.dart';

/// Tableau « à produire » : un mandant par ligne, sur le mois choisi.
class const ReportsBoardPage({
  super.key,
  required final ProduceMandant onProduce,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SubPageScaffold(
    title: 'À produire par mandant',
    fallbackRoute: RouteName.agencyReportsHome,
    body: ReportsBoardPanel(onProduce: onProduce),
  );
}

class const RegistersPage({super.key, required final String organization})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SubPageScaffold(
    title: 'Registres',
    fallbackRoute: RouteName.agencyReportsHome,
    body: RegistersPanel(organization: organization),
  );
}
