import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/routes/app_routes.dart';

/// Sortie du parcours de connexion : retour à l'écran appelant, sinon accueil.
void leaveAuthFlow(BuildContext context, {required bool signedIn}) {
  if (Navigator.canPop(context)) {
    Navigator.pop<Object?>(context, signedIn);
  } else {
    unawaited(
      Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.explore,
      ),
    );
  }
}
