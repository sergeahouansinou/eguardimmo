import 'package:flutter/material.dart';

import '../../account/widgets/planche_session_gate.dart';
import '../widgets/inbox_view.dart';

/// Onglet Messages.
class const MessagesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const PlancheSessionGate(
      title: 'Messages',
      signedOutMessage:
          'Connectez-vous pour consulter vos messages et contacter le support.',
      builder: _inbox,
    );
  }

  static Widget _inbox(BuildContext context, Object user) => const InboxView();
}
