import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/services/api_client.dart';
import '../activity/services/activity_service.dart';
import 'services/subscription_service.dart';

final List<SingleChildWidget> subscriptionProviders = [
  ProxyProvider<ApiClient, SubscriptionService>(
    update: (_, api, _) => SubscriptionService(api),
  ),
  ProxyProvider<ApiClient, ActivityService>(
    update: (_, api, _) => ActivityService(api),
  ),
];
