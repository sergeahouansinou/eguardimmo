import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../../../core/services/api_client.dart';
import '../../../services/money_access_service.dart';
import '../../../viewmodels/money_access_viewmodel.dart';
import '../../../widgets/money_org_page.dart';
import '../models/charges_choices.dart';
import '../models/charges_permissions.dart';
import '../services/charges_choices_service.dart';
import '../viewmodels/charges_choices_viewmodel.dart';

/// Page de charges : droits du rôle et choix communs (devise, biens,
/// catégories, rubriques) chargés avant les fournisseurs propres à la page.
Widget chargesOrgPage({
  required List<SingleChildWidget> Function(
    BuildContext context,
    String organization,
  )
  providers,
  required Widget child,
}) => moneyOrgPage(
  providers: (context, organization) => [
    ChangeNotifierProvider(
      create: (c) => MoneyAccessViewModel(
        MoneyAccessService(c.read<ApiClient>()),
        organization,
      )..load(),
    ),
    Provider(create: (c) => ChargesChoicesService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) =>
          ChargesChoicesViewModel(c.read<ChargesChoicesService>(), organization)
            ..load(),
    ),
    ...providers(context, organization),
  ],
  child: child,
);

extension ChargesContext on BuildContext {
  ChargesPermissions get chargesPermissions =>
      ChargesPermissions.of(watch<MoneyAccessViewModel>().state.dataOrNull);

  ChargesChoices? get chargesChoices =>
      watch<ChargesChoicesViewModel>().state.dataOrNull;
}
