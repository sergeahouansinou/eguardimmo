import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/page_routes.dart';
import '../../../core/widgets/header_back.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../auth/widgets/session_gate.dart';

/// Les écrans d'un profil n'appellent l'API qu'une fois la session vérifiée :
/// les providers de l'écran ne sont créés qu'à l'intérieur de la garde.
/// Pas de Scaffold ici : le SnackBar irait sur ce Scaffold racine et
/// recouvrirait le pied d'action de l'écran.
class const ProfileRouteGate({super.key, required final WidgetBuilder builder})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<SessionViewModel>().user != null;
    final gate = SessionGate(
      signedOutMessage: 'Connectez-vous pour accéder à votre espace.',
      builder: (context, _) => builder(context),
    );
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: ModalRoute.of(context) is! ShellRoute,
        child: signedIn ? gate : PushedFallback(child: gate),
      ),
    );
  }
}
