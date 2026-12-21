import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/routes/route_pages.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'models/campaign.dart';
import 'screens/campaign_editor_screen.dart';
import 'screens/campaign_screen.dart';
import 'screens/campaigns_screen.dart';
import 'services/campaigns_service.dart';
import 'viewmodels/campaign_editor_viewmodel.dart';
import 'viewmodels/campaign_viewmodel.dart';
import 'viewmodels/campaigns_viewmodel.dart';

Widget _gated(
  Widget Function(BuildContext context, String organization) builder,
) => ProfileRouteGate(builder: (_) => AgencyGate(builder: builder));

Widget? agencyCampaignsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyCampaigns => _gated(
    (context, organization) => ChangeNotifierProvider(
      key: ValueKey(organization),
      create: (c) =>
          CampaignsViewModel(c.read<CampaignsService>(), organization)..load(),
      child: const CampaignsScreen(),
    ),
  ),
  RouteName.agencyCampaign => resourcePage(arguments, _detail),
  RouteName.agencyNewCampaign => switch (arguments) {
    null => _editor(null),
    ItemArgs<Campaign>(:final item) => _editor(item),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

Widget _detail(String id) => _gated(
  (context, organization) => ChangeNotifierProvider(
    key: ValueKey('$organization/$id'),
    create: (c) =>
        CampaignViewModel(c.read<CampaignsService>(), organization, id)..load(),
    child: const CampaignScreen(),
  ),
);

Widget _editor(Campaign? campaign) => _gated(
  (context, organization) => ChangeNotifierProvider(
    key: ValueKey('$organization/${campaign?.id}'),
    create: (c) => CampaignEditorViewModel(
      c.read<CampaignsService>(),
      organization,
      campaign: campaign,
    )..load(),
    child: const CampaignEditorScreen(),
  ),
);
