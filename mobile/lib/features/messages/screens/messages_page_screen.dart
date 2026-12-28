import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../widgets/inbox_view.dart';

/// La boîte de messages empilée (menu agence, menu « Plus », biens du
/// propriétaire) plutôt qu'ouverte comme onglet.
class const MessagesPageScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const PlancheSessionGate(
      title: 'Messages',
      signedOutMessage: 'Connectez-vous pour consulter vos messages.',
      builder: _inbox,
    );
  }

  static Widget _inbox(BuildContext context, Object user) =>
      const InboxView(fallbackRoute: RouteName.agencyMenu);
}
