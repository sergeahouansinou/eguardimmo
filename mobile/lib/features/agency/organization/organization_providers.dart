import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/services/api_client.dart';
import 'services/organization_service.dart';

final List<SingleChildWidget> organizationProviders = [
  ProxyProvider<ApiClient, OrganizationService>(
    update: (_, api, _) => OrganizationService(api),
  ),
];
