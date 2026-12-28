import 'package:flutter/material.dart';

import '../../../notifications/widgets/notification_bell.dart';
import '../../../profiles/widgets/space_switch_button.dart';

/// Cloche des notifications de l'en-tête (`.sh-bell`) : à passer en `bell` de
/// `PlancheListHeader`. Elle lit `UnreadCountViewModel` (Provider) et ouvre
/// les notifications ; hors du barrel pour garder le kit sans routeur.
class const PlancheBell({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [SpaceSwitchButton(), NotificationBell()],
  );
}
