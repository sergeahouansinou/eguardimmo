import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/services/api_client.dart';
import 'services/team_service.dart';

final List<SingleChildWidget> teamProviders = [
  ProxyProvider<ApiClient, TeamService>(
    update: (_, api, _) => TeamService(api),
  ),
];
