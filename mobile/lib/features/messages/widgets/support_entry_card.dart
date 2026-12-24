import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/planche/planche.dart';

/// Entrée vers le support de la plateforme : un seul lien, la feature support
/// porte ses propres écrans.
class const SupportEntryCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheList(
      children: [
        PlancheRow(
          icon: PlancheIcons.of(0xf419),
          title: 'Service client',
          subtitle: 'Une question sur l’application ou votre compte ?',
          semanticLabel: 'Service client eGuardImmo. Une question sur l’application ou votre compte : ouvrez une demande.',
          onTap: () => Navigator.pushNamed<Object?>(context, RouteName.support),
        ),
      ],
    );
  }
}
