import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/api_client.dart';
import '../../organization/services/organization_service.dart';
import '../../subscription/services/subscription_service.dart';
import '../../team/services/team_service.dart';
import '../services/settings_service.dart';
import '../viewmodels/settings_offer_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';

/// Services et ViewModels d'une page de paramètres, recréés avec l'agence.
/// [withOffer] ajoute la lecture du titulaire et de l'abonnement du hub.
class const SettingsScope({
  super.key,
  required final String organization,
  required final Widget child,
  final bool withOffer = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MultiProvider(
    key: ValueKey(organization),
    providers: [
      Provider<SettingsService>(
        create: (c) => SettingsService(c.read<ApiClient>()),
      ),
      ChangeNotifierProvider<SettingsViewModel>(
        create: (c) => SettingsViewModel(
          c.read<SettingsService>(),
          c.read<OrganizationService>(),
          organization,
        )..load(),
      ),
      if (withOffer)
        ChangeNotifierProvider<SettingsOfferViewModel>(
          create: (c) => SettingsOfferViewModel(
            c.read<TeamService>(),
            c.read<SubscriptionService>(),
            organization,
          )..load(),
        ),
    ],
    child: child,
  );
}
