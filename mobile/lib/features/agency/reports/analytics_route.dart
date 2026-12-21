import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import 'display/analytics_display_specs.dart';
import 'models/analytics_models.dart';
import 'screens/analytics_screen.dart';
import 'services/analytics_service.dart';
import 'viewmodels/analytics_viewmodel.dart';
import 'viewmodels/finance_viewmodels.dart';

class const AnalyticsRoute({super.key, required final String organization})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MultiProvider(
    key: ValueKey('analytique-$organization'),
    providers: [
      Provider(create: (c) => AnalyticsService(c.read<ApiClient>())),
      ChangeNotifierProvider(
        create: (c) => AnalyticsViewModel(
          c.read<AnalyticsService>(),
          organization,
          c.read<AppClock>(),
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (c) => FinanceRevenueViewModel(
          c.read<AnalyticsService>(),
          organization,
          c.read<AppClock>(),
        ),
      ),
      ChangeNotifierProvider(
        create: (c) => FinanceOccupancyViewModel(
          c.read<AnalyticsService>(),
          organization,
          c.read<AppClock>(),
        ),
      ),
      ChangeNotifierProvider(
        create: (c) =>
            FinanceAgingViewModel(c.read<AnalyticsService>(), organization),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<AnalyticsMandant>(analyticsMandantsDisplay)
              ..load(),
      ),
    ],
    child: const AnalyticsScreen(),
  );
}
