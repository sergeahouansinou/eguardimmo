import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/routes/route_pages.dart';
import '../../../../../core/services/api_client.dart';
import '../../money_route_names.dart';
import '../charges_route_names.dart';
import '../common/viewmodels/charges_choices_viewmodel.dart';
import '../common/widgets/charges_org_page.dart';
import 'display/regularization_display_specs.dart';
import 'models/exercise.dart';
import 'models/statement_overview.dart';
import 'screens/exercise_screen.dart';
import 'screens/exercises_screen.dart';
import 'screens/keys_screen.dart';
import 'screens/regularization_form_screen.dart';
import 'screens/regularizations_screen.dart';
import 'screens/statement_screen.dart';
import 'services/exercises_service.dart';
import 'services/keys_service.dart';
import 'services/regularization_lookup_service.dart';
import 'services/statements_service.dart';
import 'viewmodels/exercise_viewmodel.dart';
import 'viewmodels/exercises_viewmodel.dart';
import 'viewmodels/keys_viewmodel.dart';
import 'viewmodels/regularization_form_viewmodel.dart';
import 'viewmodels/statement_viewmodel.dart';
import 'viewmodels/statements_overview_viewmodel.dart';

Widget _page({
  required List<SingleChildWidget> Function(BuildContext context, String org)
  providers,
  required Widget child,
}) => chargesOrgPage(
  providers: (context, organization) => [
    Provider(create: (c) => ExercisesService(c.read<ApiClient>())),
    Provider(create: (c) => StatementsService(c.read<ApiClient>())),
    Provider(create: (c) => KeysService(c.read<ApiClient>())),
    Provider(create: (c) => RegularizationLookupService(c.read<ApiClient>())),
    ...providers(context, organization),
  ],
  child: child,
);

Widget _keysPage(String propertyId) => _page(
  providers: (context, org) => [
    ChangeNotifierProvider(
      key: ValueKey(propertyId),
      create: (c) => KeysViewModel(
        c.read<KeysService>(),
        c.read<ChargesChoicesViewModel>().unitsOf,
        org,
        propertyId,
      )..load(),
    ),
  ],
  child: const KeysScreen(),
);

Widget _statementPage(String id, StatementRow? row) => _page(
  providers: (context, org) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => StatementViewModel(
        c.read<StatementsService>(),
        c.read<ExercisesService>(),
        org,
        id,
        row: row,
      )..load(),
    ),
  ],
  child: const StatementScreen(),
);

Widget? regularizationPage(String? name, Object? arguments) => switch (name) {
  MoneyRoutes.exercises => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) =>
            StatementsOverviewViewModel(c.read<StatementsService>(), org)
              ..load(),
      ),
    ],
    child: const RegularizationsScreen(),
  ),
  ChargesRoutes.statements => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) =>
            ExercisesViewModel(c.read<ExercisesService>(), org)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<Exercise>(exercisesDisplay)..load(),
      ),
    ],
    child: const ExercisesScreen(),
  ),
  ChargesRoutes.exercise => resourcePage(
    arguments,
    (id) => _page(
      providers: (context, org) => [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => ExerciseViewModel(
            c.read<ExercisesService>(),
            c.read<StatementsService>(),
            c.read<KeysService>(),
            c.read<ChargesChoicesViewModel>().unitsOf,
            org,
            id,
          )..load(),
        ),
      ],
      child: ExerciseScreen(
        startEditing: switch (arguments) {
          ResourceArgs(:final tab) => tab == 1,
          _ => false,
        },
      ),
    ),
  ),
  ChargesRoutes.exerciseNew => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) => RegularizationFormViewModel(
          c.read<ExercisesService>(),
          c.read<RegularizationLookupService>(),
          org,
        ),
      ),
    ],
    child: const RegularizationFormScreen(),
  ),
  ChargesRoutes.keys => switch (arguments) {
    final ResourceArgs args when args.isValid => _keysPage(args.id),
    _ => _page(providers: (_, _) => [], child: const PropertyChooserScreen()),
  },
  ChargesRoutes.statement => switch (arguments) {
    ItemArgs<StatementRow>(:final item) => _statementPage(item.id, item),
    _ => resourcePage(arguments, (id) => _statementPage(id, null)),
  },
  _ => null,
};

const Map<String, String> regularizationParents = {
  MoneyRoutes.exercises: RouteName.agencyMoneyHome,
  ChargesRoutes.statements: MoneyRoutes.exercises,
  ChargesRoutes.exercise: ChargesRoutes.statements,
  ChargesRoutes.exerciseNew: MoneyRoutes.exercises,
  ChargesRoutes.keys: ChargesRoutes.statements,
  ChargesRoutes.statement: MoneyRoutes.exercises,
};
