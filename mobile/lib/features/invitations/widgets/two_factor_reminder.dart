import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/planche/planche.dart';

/// Carte `.card.bar` : l'agence exige la double authentification, que le
/// compte n'a pas encore. Mène à l'écran de double authentification.
class const TwoFactorReminder({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheList(
      children: [
        PlancheRow(
          title: 'Double authentification requise',
          subtitle: 'Elle est exigée pour rejoindre une agence.',
          icon: PlancheIcons.lockShieldFill,
          iconTone: PlancheTone.warning,
          showChevron: true,
          onTap: () =>
              Navigator.of(context)
                  .pushNamed<Object?>(RouteName.accountTwoFactor),
        ),
      ],
    );
  }
}
