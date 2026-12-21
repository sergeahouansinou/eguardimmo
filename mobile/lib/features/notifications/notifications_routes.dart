import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import 'screens/notification_preferences_screen.dart';
import 'screens/notifications_screen.dart';
import 'services/notifications_service.dart';
import 'viewmodels/notifications_viewmodel.dart';
import 'viewmodels/preferences_viewmodel.dart';

Widget? notificationsPage(String? name) => switch (name) {
  RouteName.notifications => ChangeNotifierProvider(
    create: (context) =>
        NotificationsViewModel(context.read<NotificationsService>())..load(),
    child: const NotificationsScreen(),
  ),
  RouteName.accountNotificationPrefs => ChangeNotifierProvider(
    create: (context) =>
        PreferencesViewModel(context.read<NotificationsService>())..load(),
    child: const NotificationPreferencesScreen(),
  ),
  _ => null,
};
