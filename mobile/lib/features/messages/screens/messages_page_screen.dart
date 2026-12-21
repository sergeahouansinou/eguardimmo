import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/widgets/session_gate.dart';
import '../widgets/inbox_view.dart';

/// La boîte de messages ouverte comme page (depuis le menu agence) plutôt
/// que comme onglet.
class const MessagesPageScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const SubPageScaffold(
      title: 'Messagerie',
      fallbackRoute: RouteName.agencyMenu,
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour consulter vos messages.',
        builder: _inbox,
      ),
    );
  }

  static Widget _inbox(BuildContext context, Object user) => const InboxView();
}
