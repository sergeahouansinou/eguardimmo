import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/planche/planche.dart';
import '../../auth/models/app_user.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../auth/widgets/session_gate.dart';

/// Écran de compte à la manière des planches : [builder] reçoit la personne
/// connectée ; sinon l'en-tête reste et [SessionGate] dit pourquoi.
class const PlancheSessionGate({
  super.key,
  required final String title,
  required final String signedOutMessage,
  required final Widget Function(BuildContext context, AppUser user) builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionViewModel>().user;
    if (user != null) return builder(context, user);
    return PlancheScaffold(
      title: title,
      body: SessionGate(
        signedOutMessage: signedOutMessage,
        builder: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}
