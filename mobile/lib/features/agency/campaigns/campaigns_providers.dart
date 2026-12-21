import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/services/api_client.dart';
import 'services/campaigns_service.dart';

final List<SingleChildWidget> campaignsProviders = [
  ProxyProvider<ApiClient, CampaignsService>(
    update: (_, api, _) => CampaignsService(api),
  ),
];
